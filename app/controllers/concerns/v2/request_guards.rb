# Refuses requests the v2 API can not answer correctly, with a 400 (or a 409) instead of a wrong
# answer or a 500:
# - an id in the body that is not the id in the URL (Graphiti would change the record of the body)
# - a write body that is not a JSON:API object
# - a page that is not a positive number, an include deeper than amber-ui uses, a sort on a
#   relationship (Graphiti ignores it unless that relationship is included) and a blank value for a
#   filter that is not text (`filter[me]` without a value would return every user). A blank text
#   filter, such as an empty search, is left out.
# - a null byte anywhere (the database refuses it)
# `?paginate=false` (Graphiti's switch to return everything) is ignored.
module V2::RequestGuards
  extend ActiveSupport::Concern

  # amber-ui includes at most `transactions.collection`
  MAX_INCLUDE_DEPTH = 2
  # 10.000 pages of at most 100 records: far beyond any list, and the offset stays a valid number
  MAX_PAGE_NUMBER = 10_000

  included do
    before_action :reject_null_bytes
    before_action { params.delete(:paginate) }
    before_action :reject_invalid_query, only: %i[index show]
    before_action :reject_malformed_payload, only: %i[create update]
    before_action :reject_id_mismatch, only: %i[show update destroy]
  end

  private

  def reject_null_bytes
    return unless contains_null_byte?(params.to_unsafe_h)

    render_error(status: :bad_request, title: 'Invalid character', detail: 'The request contains a null byte')
  end

  def contains_null_byte?(value)
    case value
    when Hash then value.any? { |key, item| contains_null_byte?(key) || contains_null_byte?(item) }
    when Array then value.any? { |item| contains_null_byte?(item) }
    when String then value.include?("\u0000")
    else false
    end
  end

  def reject_invalid_query
    detail = invalid_page_detail || invalid_include_detail || invalid_sort_detail || blank_filter_detail
    render_error(status: :bad_request, title: 'Invalid request', detail:) if detail
  end

  # page[number], page[size] and page[offset], also per include (page[groups][size])
  def invalid_page_detail
    page = params[:page]
    return if page.nil?
    return 'page must be an object, like page[number]=1' unless page.is_a?(ActionController::Parameters)

    pages = [page] + page.values.grep(ActionController::Parameters)
    'page[number] and page[size] must be positive, page[offset] at least 0' unless pages.all? { |p| valid_page?(p) }
  end

  def valid_page?(page)
    page.each_pair.all? do |key, value|
      value.is_a?(ActionController::Parameters) || valid_page_value?(key, Integer(value.to_s, exception: false))
    end
  end

  def valid_page_value?(key, number)
    case key
    when 'number' then number&.between?(1, MAX_PAGE_NUMBER)
    when 'size' then number&.positive?
    when 'offset' then number && !number.negative?
    else true
    end
  end

  def invalid_include_detail
    paths = params[:include].to_s.split(',')
    return unless paths.any? { |path| path.count('.') >= MAX_INCLUDE_DEPTH }

    "an include can be at most #{MAX_INCLUDE_DEPTH} relationships deep"
  end

  def invalid_sort_detail
    sort = params[:sort].to_s.split(',').find { |field| field.include?('.') }
    return unless sort

    "#{sort} sorts on a relationship, use an attribute of #{resource_class.type} (like form_respond_until)"
  end

  # A blank text filter (an empty search box) filters nothing; another blank filter is refused
  def blank_filter_detail
    filters = params[:filter]
    return unless filters.is_a?(ActionController::Parameters)

    text, other = blank_filters(filters).partition { |name| filter_type(name) == :string }
    text.each { |name| filters.delete(name) }
    name = other.find { |key| filter_type(key) }
    "filter[#{name}] needs a value" if name
  end

  def blank_filters(filters)
    filters.keys.select { |name| filters[name].blank? && !filters[name].is_a?(ActionController::Parameters) }
  end

  # nil when the resource has no such filter (Graphiti reports that itself)
  def filter_type(name)
    resource_class.filters[name.to_sym]&.dig(:type)
  end

  def reject_malformed_payload
    data = params[:data]
    return if data.is_a?(ActionController::Parameters) && well_formed?(data)

    render_error(status: :bad_request, title: 'Invalid document',
                 detail: 'data must be an object, with an object of attributes and of relationships')
  end

  def well_formed?(data)
    attributes = data[:attributes]
    relationships = data[:relationships]
    return false unless attributes.nil? || attributes.is_a?(ActionController::Parameters)
    return true if relationships.nil?

    relationships.is_a?(ActionController::Parameters) &&
      relationships.values.all?(ActionController::Parameters)
  end

  # Graphiti finds the record by the id in the body, so a different id would change another record
  # than the one in the URL (and checks such as the old password would look at the wrong user)
  def reject_id_mismatch
    data = params[:data]
    body_id = data[:id] if data.is_a?(ActionController::Parameters)
    return if body_id.nil? || body_id.to_s == params[:id].to_s

    render_error(status: :conflict, title: 'Conflict', detail: 'The id in the body does not match the id in the URL')
  end
end
