class V1::ApplicationResource < JSONAPI::Resource
  include MarkdownHelper
  include JSONAPI::Authorization::PunditScopedResource

  abstract

  attributes :created_at, :updated_at

  filter :search

  # Sorts a TimestampFlag (e.g. pinned) on whether its timestamp (pinned_at) is set (#436)
  def self.apply_sort(records, order_options, context = {})
    flags = _model_class.try(:timestamp_flags) || {}
    records = undistinct(records, order_options.keys.map(&:to_s).intersect?(flags.keys))

    order_options.reduce(records) do |sorted, (field, direction)|
      column = flags[field.to_s]
      next super(sorted, { field => direction }, context) unless column

      sorted.order(sorted.arel_table[column].not_eq(nil).public_send(direction))
    end
  end

  # SELECT DISTINCT can't ORDER BY an expression, so deduplicate in a subquery instead
  def self.undistinct(records, sorts_on_flag)
    return records unless sorts_on_flag && records.distinct_value

    _model_class.where(id: records.unscope(:order).select(:id))
  end

  # simplecov:disable
  def self.creatable_fields(_context)
    []
  end
  # simplecov:enable

  def self.updatable_fields(context)
    creatable_fields(context)
  end

  # simplecov:disable
  def self.searchable_fields
    []
  end
  # simplecov:enable

  def self.apply_filter(records, filter, value, options)
    # Monkeypatch for weird bug in filter method
    # When defining a filter on application level
    # it will be applied before knowing which resource it is in
    # When doing it with overwriting apply_filter (as done here) it knows which resource it is
    case filter
    when :search
      search(records, value)
    else
      super
    end
  end

  def self.search(records, value)
    return records if records == []

    arel = records.first.class.arel_table
    value.each do |val|
      val.split.each do |word|
        records = records.where(
          searchable_fields.map { |field| arel[field].lower.matches("%#{word.downcase}%") }.inject(:or)
        )
      end
    end
    records
  end

  def self.records(options = {})
    is_index = options.fetch(:context, {}).fetch(:action, {}) == 'index'
    includes = options.fetch(:includes, {}) || []
    records ||= _model_class.includes(includes)
    if is_index
      records = Pundit.policy_scope!(current_user_or_application(options),
                                     _model_class).includes(includes)
    end
    records
  end

  def read_permission?
    current_user&.permission?(:read, @model)
  end

  def update_permission?
    current_user&.permission?(:update, @model)
  end

  def self.user_can_create_or_update?(context)
    context[:user]&.permission?(:create, _model_class) ||
      context[:user]&.permission?(:update, _model_class)
  end

  def current_user
    context.fetch(:user)
  end

  # simplecov:disable
  def current_application
    context.fetch(:application)
  end
  # simplecov:enable

  def self.current_user_or_application(options)
    options.fetch(:context).fetch(:user) || options.fetch(:context).fetch(:application)
  end
end
