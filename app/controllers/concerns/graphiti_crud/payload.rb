# frozen_string_literal: true

module GraphitiCrud
  # Turns request params into what Graphiti gets to see.
  #
  # * Unknown attributes and attributes this user may not write (for this
  #   record) are dropped, like `raise_if_parameters_not_allowed = false` did
  #   with jsonapi-resources.
  # * Relationship linkage is turned into foreign keys (`group_id`,
  #   `permission_ids`) that V1::ApplicationResource#assign_attributes applies.
  #   Graphiti "sideposting" is not exposed: it would also update the related
  #   records without authorization.
  module Payload
    extend ActiveSupport::Concern

    private

    def graphiti_params
      graphiti_params = params.to_unsafe_h.deep_symbolize_keys
      graphiti_params[:sort] = normalized_sort(graphiti_params[:sort]) if graphiti_params[:sort].present?
      # jsonapi-resources accepted quoted include paths (include="groups")
      graphiti_params[:include] = graphiti_params[:include].delete('"') if graphiti_params[:include].is_a?(String)
      graphiti_params
    end

    # jsonapi-resources sorted on related attributes with a dot
    # (`-form.respond_until`). Map those onto the resource's named sorts
    # (`form_respond_until`) and reject the others, as before.
    def normalized_sort(sort)
      sort.to_s.split(',').map { |key| key.include?('.') ? related_sort(key) : key }.join(',')
    end

    def related_sort(key)
      name = key.delete_prefix('-').tr('.', '_')
      unless resource_class.config[:sorts].key?(name.to_sym)
        raise invalid_request_error(:sort, :invalid, "#{key} is not a valid sort")
      end

      key.start_with?('-') ? "-#{name}" : name
    end

    # `record` is the record being updated (nil on create); writable guards
    # read it from the context.
    def sanitized_payload(record:)
      graphiti_context[:record] = record
      payload = graphiti_params.except(:included)
      payload[:data] = sanitized_data(payload[:data] || {}, record)
      payload[:id] = record.id.to_s if record
      payload
    end

    def sanitized_data(data, record)
      relationship_keys = extract_relationship_keys(data[:relationships])
      graphiti_context[:relationship_keys] = { resource_class => relationship_keys }

      # The record was authorized by its URL id; never let the body point elsewhere
      { type: resource_class.type.to_s, attributes: writable_attributes(data[:attributes]) }
        .merge(record ? { id: record.id.to_s } : {})
    end

    def writable_attributes(attributes)
      return {} unless attributes.is_a?(Hash)

      resource = resource_class.new
      attributes.select do |name, _value|
        name.to_sym != :id && resource.get_attr(name, :writable, request: true)
      end
    end

    def extract_relationship_keys(relationships)
      return {} unless relationships.is_a?(Hash)

      relationships.each_with_object({}) do |(name, relationship), keys|
        sideload = resource_class.sideload(name.to_sym)
        next unless relationship_writable?(sideload) && relationship.is_a?(Hash) && relationship.key?(:data)

        keys.merge!(relationship_linkage(sideload, relationship[:data]))
      end
    end

    # `writable:` on a relationship is either a boolean or, like attribute
    # guards, the name of a resource method.
    def relationship_writable?(sideload)
      return false unless sideload

      guard = sideload.instance_variable_get(:@writable)
      guard.is_a?(Symbol) ? resource_class.new.public_send(guard) : guard == true
    end

    def relationship_linkage(sideload, data)
      if sideload.type == :belongs_to
        id = data.is_a?(Hash) ? data[:id].presence : nil
        ensure_related_records_exist!(sideload, [id].compact)
        { sideload.foreign_key => id }
      else
        ids = linkage_ids(data)
        ensure_related_records_exist!(sideload, ids)
        { "#{sideload.name.to_s.singularize}_ids": ids }
      end
    end

    def linkage_ids(data)
      linkage_entries(data).filter_map { |entry| entry.is_a?(Hash) ? entry[:id].presence : nil }
    end

    # Form-encoded arrays arrive as { '0' => {...}, '1' => {...} }
    def linkage_entries(data)
      return Array(data) unless data.is_a?(Hash)

      data.key?(:id) ? [data] : data.values
    end

    def ensure_related_records_exist!(sideload, ids)
      return if ids.empty?
      return if sideload.resource_class.model.where(id: ids).count == ids.uniq.size

      raise invalid_request_error(:"data.relationships.#{sideload.name}", :not_found, 'could not be found')
    end

    def relationship_id(name)
      data = params.dig(:data, :relationships, name, :data)
      data[:id].presence if data.respond_to?(:key?)
    end
  end
end
