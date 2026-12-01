# frozen_string_literal: true

class V1::ApplicationResource
  # Class-level helpers shared by all V1 resources.
  module Dsl
    # jsonapi-resources always rendered the linkage ({ type, id }) of to-one
    # relationships (always_include_linkage_data); the frontend relies on it.
    def belongs_to(name, opts = {}, &)
      super(name, { always_include_resource_ids: true }.merge(opts), &)
    end

    # To-many relationship read through a model association or method that is
    # not a plain foreign key (has_many :through, scoped associations, methods
    # like User#permissions). The serializer reads `parent.public_send(name)`
    # for both linkage and included records, so the sideload only preloads the
    # association to avoid N+1 queries.
    def to_many_through(name, resource:, **opts)
      has_many(name, resource:, link: false, **opts) do
        scope do |_parent_ids, parents|
          if parents.first.class.reflect_on_association(name)
            ActiveRecord::Associations::Preloader.new(records: parents, associations: name).call
          end
          ids = parents.flat_map { |parent| parent.public_send(name).map(&:id) }
          resource.model.where(id: ids.uniq)
        end

        assign { |_parents, _children| nil }
      end
    end

    # A filter that narrows the scope whenever it is present
    # (`?filter[upcoming]`, `?filter[upcoming]=true`), like the old
    # jsonapi-resources filters that ignored their value. Only an explicit
    # `false` disables it.
    def scope_filter(name, &block)
      filter name, :string, single: true do
        eq do |scope, value|
          value.to_s == 'false' ? scope : instance_exec(scope, &block)
        end
      end
    end

    def with_timestamps
      attribute :created_at, :datetime
      attribute :updated_at, :datetime
    end

    # Registers the fields `?filter[search]=` matches on (case-insensitive,
    # every word must match one of the fields).
    def searchable_fields(*fields)
      return @searchable_fields || [] if fields.empty?

      @searchable_fields = fields
      filter :search, :string do
        eq do |scope, value|
          self.class.search(scope, Array(value).join(' '))
        end
      end
      fields
    end

    def search(scope, value)
      arel = scope.model.arel_table
      value.split.reduce(scope) do |result, word|
        conditions = searchable_fields.map { |field| arel[field].lower.matches("%#{word.downcase}%") }
        result.where(conditions.inject(:or))
      end
    end

    # belongs_to relationships always render their linkage ({ type, id }),
    # which reads the association; lists preload them to avoid N+1 queries.
    def linkage_associations
      sideloads.values.filter_map do |sideload|
        next unless sideload.type == :belongs_to && sideload.always_include_resource_ids?

        sideload.association_name if model.reflect_on_association(sideload.association_name)
      end
    end

    # Attribute names the current context may read on `model` (the old
    # `fetchable_fields`). Must be called inside Graphiti.with_context.
    def readable_attribute_names(model)
      resource = new
      attributes.filter_map do |name, config|
        guard = config[:readable]
        next name if guard == true
        next unless guard.is_a?(Symbol)

        method = resource.method(guard)
        name if method.arity.zero? ? method.call : method.call(model)
      end
    end
  end
end
