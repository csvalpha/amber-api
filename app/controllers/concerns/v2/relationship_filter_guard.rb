# Graphiti reads filter[<relationship>]=value as a filter on that relationship: it drops it
# (filter[user]=1 returns every record) or raises when the relationship is included. Foreign keys
# are filtered as filter[user_id], so a plain value on a relationship name is a bad request.
# Filters a resource declares itself (filter[group]=Leden on users) and filters on an attribute of
# the relationship (filter[collection][id]=1) are left alone.
module V2::RelationshipFilterGuard
  extend ActiveSupport::Concern

  included do
    before_action :reject_relationship_filters, only: %i[index show]
  end

  private

  def reject_relationship_filters
    name = relationship_filter_name
    return unless name

    render_error(status: :bad_request, title: 'Invalid filter',
                 detail: "#{name} is a relationship, filter on its foreign key (like #{name}_id) instead")
  end

  def relationship_filter_name
    filters = params[:filter]
    return unless filters.respond_to?(:each_pair)

    filters.keys.find { |key| !filters[key].respond_to?(:each_pair) && relationship_without_filter?(key.to_sym) }
  end

  def relationship_without_filter?(name)
    resource_class.sideloads.key?(name) && !resource_class.filters.key?(name)
  end
end
