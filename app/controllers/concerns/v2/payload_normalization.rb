# Makes a write payload as amber-ui (ember-data) sends it acceptable for Graphiti, like v1 did:
#
# 1. A relationship without a `method` is plain linkage, not a sidepost. Graphiti would treat it as
#    an update of the related record, so it becomes a foreign key attribute instead:
#    `group: { data: { type: 'groups', id: 1 } }` becomes `group_id: 1` and
#    `permissions: { data: [{ type: 'permissions', id: 1 }] }` becomes `permission_ids: [1]`.
#    A relationship sent with a `method` (sideposting) is left alone. Like in v1, relationships are
#    the only way to link records: a foreign key sent as an attribute (`group_id`) is dropped.
# 2. ember-data sends every attribute, including read-only ones such as `created_at`. Graphiti
#    rejects those with a 400, so attributes this user may not write are dropped, like v1 did.
#    Whether an attribute is writable comes from the resource (`writable:` and its guards).
# 3. Records get their id from the database: an id sent with a create is dropped, like v1 did.
# 4. A linked record that does not exist is a 404, like v1 (a foreign key would make it a 500, and
#    without one the record would point at nothing). Only for links this user may write: ember-data
#    also sends the author, whose account may be deleted.
module V2::PayloadNormalization
  extend ActiveSupport::Concern

  private

  def normalize_payload
    data = params[:data]
    return unless data.is_a?(ActionController::Parameters)

    data.delete(:id) if action_name == 'create'
    unless data[:attributes].is_a?(ActionController::Parameters)
      data[:attributes] = ActionController::Parameters.new({})
    end
    remove_foreign_keys(data[:attributes])
    links = relationships_to_foreign_keys(data)
    remove_unwritable_attributes(data)
    ensure_links_exist(links, data)
  end

  def remove_foreign_keys(attributes)
    foreign_keys = resource_class.sideloads.values.filter_map do |sideload|
      sideload.foreign_key if sideload.type == :belongs_to
    end
    names = attributes.keys.select { |name| foreign_keys.include?(name.to_sym) || name.to_s.end_with?('_ids') }
    names.each { |name| attributes.delete(name) }
  end

  # Returns the foreign key of each link, by relationship name
  def relationships_to_foreign_keys(data)
    relationships = data[:relationships]
    return {} unless relationships.is_a?(ActionController::Parameters)

    names = relationships.keys.reject { |name| sidepost?(relationships[name]) }
    links = names.index_with { |name| link(data[:attributes], name, relationships.delete(name).try(:[], :data)) }
    data.delete(:relationships) if relationships.empty?
    links.compact
  end

  def link(attributes, name, linkage)
    key = foreign_key_for(name, linkage)
    return unless key

    attributes[key] = linkage_ids(linkage)
    key
  end

  def sidepost?(relationship)
    Array.wrap(relationship.try(:[], :data)).any? { |item| item.try(:[], :method).present? }
  end

  def foreign_key_for(name, linkage)
    return :"#{name.to_s.singularize}_ids" if linkage.is_a?(Array)

    sideload = resource_class.sideload(name.to_sym)
    sideload.foreign_key if sideload&.type == :belongs_to
  end

  def ensure_links_exist(links, data)
    links.each { |name, key| ensure_linked_records_exist(name, data[:attributes][key]) }
  end

  def ensure_linked_records_exist(name, ids)
    model = resource_class.sideload(name.to_sym)&.resource&.model
    wanted = Array.wrap(ids).compact.map(&:to_s).uniq
    return if model.nil? || wanted.empty?
    return if model.where(id: wanted).count == wanted.size

    raise ActiveRecord::RecordNotFound, "#{name} not found"
  end

  def linkage_ids(linkage)
    return linkage.pluck(:id) if linkage.is_a?(Array)

    linkage.try(:[], :id)
  end

  def remove_unwritable_attributes(data)
    attributes = data[:attributes]
    resource = resource_class.new

    unwritable = resource.with_guarded_write(action_name.to_sym, data[:id] || params[:id]) do
      attributes.keys.reject { |name| resource.get_attr(name, :writable, request: true) }
    end
    unwritable.each { |name| attributes.delete(name) }
  end
end
