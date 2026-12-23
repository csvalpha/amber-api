# Refuses query parameters the v2 API can not answer correctly, with a 400 instead of a wrong answer
# or a 500 (see also V2::RequestGuards):
# - parameters of the wrong shape (`filter=5`, `sort[]=id`, a list as a filter value)
# - an include deeper than amber-ui uses, also on writes (they render their includes)
# - a page that is not a positive number, a sort on a relationship (Graphiti ignores it unless that
#   relationship is included), an operator a filter does not support and a blank value for a filter
#   that is not text (`filter[me]` without a value would return every user). A blank text filter,
#   such as an empty search, is left out.
module V2::QueryGuards
  extend ActiveSupport::Concern

  # amber-ui includes at most `transactions.collection`
  MAX_INCLUDE_DEPTH = 2
  # 10.000 pages of at most 100 records: far beyond any list, and the offset stays a valid number
  MAX_PAGE_NUMBER = 10_000
  MAX_OFFSET = 1_000_000
  # The query parameters that are an object (filter[name]=...) or text (sort=name)
  OBJECT_PARAMS = %i[filter page stats fields extra_fields].freeze
  TEXT_PARAMS = %i[sort include].freeze

  included do
    before_action :reject_malformed_query
    before_action :reject_invalid_query, only: %i[index show]
  end

  private

  def reject_malformed_query
    detail = not_an_object_detail || not_text_detail || list_detail || invalid_include_detail
    render_error(status: :bad_request, title: 'Invalid request', detail:) if detail
  end

  def reject_invalid_query
    detail = invalid_page_detail || invalid_sort_detail || invalid_operator_detail || blank_filter_detail
    render_error(status: :bad_request, title: 'Invalid request', detail:) if detail
  end

  def not_an_object_detail
    name = OBJECT_PARAMS.find { |key| params.key?(key) && !params[key].is_a?(ActionController::Parameters) }
    "#{name} must be an object, like #{name}[name]=value" if name
  end

  def not_text_detail
    name = TEXT_PARAMS.find { |key| params.key?(key) && !params[key].is_a?(String) }
    "#{name} must be text, like #{name}=name" if name
  end

  def list_detail
    name = OBJECT_PARAMS.find { |key| contains_list?(params[key]) }
    "#{name} can not contain a list, separate values with a comma" if name
  end

  def contains_list?(value)
    case value
    when ActionController::Parameters then value.values.any? { |item| contains_list?(item) }
    when Array then true
    else false
    end
  end

  def invalid_include_detail
    paths = params[:include].to_s.split(',')
    return unless paths.any? { |path| path.count('.') >= MAX_INCLUDE_DEPTH }

    "an include can be at most #{MAX_INCLUDE_DEPTH} relationships deep"
  end

  # page[number], page[size] and page[offset], also per include (page[groups][size] or page[groups.size])
  def invalid_page_detail
    pages = [params[:page]].compact
    pages += pages.first.values.grep(ActionController::Parameters) if pages.any?
    'page takes number, size and offset: positive numbers (offset at least 0)' unless pages.all? { |p| valid_page?(p) }
  end

  def valid_page?(page)
    page.each_pair.all? do |key, value|
      value.is_a?(ActionController::Parameters) ||
        valid_page_value?(key.to_s.split('.').last, Integer(value.to_s, exception: false))
    end
  end

  def valid_page_value?(key, number)
    case key
    when 'number' then number&.between?(1, MAX_PAGE_NUMBER)
    when 'size' then number&.positive?
    when 'offset' then number&.between?(0, MAX_OFFSET)
    else false
    end
  end

  def invalid_sort_detail
    sort = params[:sort].to_s.split(',').find { |field| field.include?('.') }
    return unless sort

    "#{sort} sorts on a relationship, use an attribute of #{resource_class.type} (like form_respond_until)"
  end

  # A filter with code of its own (filter :me do eq ... end) supports only the operators it defines:
  # Graphiti would query a column of that name for the others
  def invalid_operator_detail
    params[:filter]&.each_pair do |name, value|
      next unless value.is_a?(ActionController::Parameters)

      operator = value.keys.find { |key| !supported_operator?(name, key) }
      return "filter[#{name}] does not support #{operator}" if operator
    end
    nil
  end

  def supported_operator?(name, operator)
    operators = resource_class.filters[name.to_sym]&.dig(:operators)
    return true unless operators # Graphiti reports an unknown filter itself

    custom = operators.values.any?
    operators.key?(operator.to_sym) && (!custom || operators[operator.to_sym])
  end

  # A blank text filter (an empty search box) filters nothing; another blank filter is refused
  def blank_filter_detail
    filters = params[:filter]
    return unless filters

    text, other = filters.keys.select { |name| blank_filter?(name, filters[name]) }
                         .partition { |name| filter_type(name) == :string }
    text.each { |name| filters.delete(name) }
    name = other.find { |key| filter_type(key) }
    "filter[#{name}] needs a value" if name
  end

  # Also a blank operator (filter[me][eq]=): a text filter loses the operator, another is refused
  def blank_filter?(name, value)
    return value.blank? unless value.is_a?(ActionController::Parameters)

    value.compact_blank! if filter_type(name) == :string
    value.empty? || value.values.any?(&:blank?)
  end

  # nil when the resource has no such filter (Graphiti reports that itself)
  def filter_type(name)
    resource_class.filters[name.to_sym]&.dig(:type)
  end
end
