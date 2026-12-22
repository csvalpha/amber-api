# Base resource of the Graphiti (v2) API. `context` is the V2 controller, so `context.current_user`
# and `context.pundit_user` (the user or the OAuth application) are available.
class V2::ApplicationResource < Graphiti::Resource
  include MarkdownHelper

  self.abstract_class = true
  self.adapter = Graphiti::Adapters::ActiveRecord

  # Links are relative ('/v2/groups/1'), so they also work behind the /api proxy of amber-ui.
  # The inferred endpoint already contains '/v2' (from V2::...Resource).
  self.base_url = nil
  self.endpoint_namespace = ''

  # Filters are opt-in, so no one can filter on (and so learn about) a field they can not read
  self.attributes_filterable_by_default = false
  # Relationship writes are opt-in: plain linkage is turned into foreign keys (see V2::PayloadNormalization),
  # only relationships that accept sideposting are writable
  self.relationships_writable_by_default = false

  self.page_default_size = 25
  self.page_max_size = 100

  # Graphiti's ActiveRecord adapter paginates with Kaminari; plain limit/offset needs no extra gem
  paginate do |scope, number, size, _context, offset|
    scope.limit(size).offset(((number - 1) * size) + offset.to_i)
  end

  attribute :id, :integer_id, writable: false, filterable: true
  attribute :created_at, :datetime, writable: false
  attribute :updated_at, :datetime, writable: false

  # V2::Form::FormResource serves Form::Form
  def self.infer_model
    return unless name

    name.delete_prefix('V2::').delete_suffix('Resource').safe_constantize
  end

  # Adds filter[search], matching every word against any of the given columns (like v1). A blank
  # search matches everything; % and _ are matched as themselves, not as wildcards.
  def self.searchable(*fields)
    filter :search, :string, single: true do
      eq { |scope, value| V2::ApplicationResource.search(scope, fields, value) }
    end
  end

  def self.search(scope, fields, value)
    Array(value).join(' ').split.reduce(scope) do |records, word|
      pattern = "%#{ActiveRecord::Base.sanitize_sql_like(word.downcase)}%"
      records.where(fields.map { |field| scope.arel_table[field].lower.matches(pattern) }.inject(:or))
    end
  end

  # A yes/no flag stored as a timestamp (see TimestampFlag), sorted on whether the timestamp is set
  def self.flag_attribute(name, **)
    attribute(name, :boolean, **)
    column = model.timestamp_flags.fetch(name.to_s)
    sort name do |scope, direction|
      scope.order(scope.arel_table[column].not_eq(nil).public_send(direction))
    end
  end

  # Sets the author of a new record to the current user
  def self.sets_author(association = :author)
    before_save(only: [:create]) do |record|
      record.public_send(:"#{association}=", context.current_user)
    end
  end

  # Only members of the group may place a record in it, unless they may update all records (like v1).
  # The group is in the given relationship, e.g. requires_group_membership(:moderator_group).
  def self.requires_group_membership(relationship = :group)
    before_save do |record|
      group = record.public_send(relationship)
      next if group.nil? || context.current_user.permission?(:update, record)
      raise AmberError::NotMemberOfGroupError, relationship unless context.current_user.current_group_member?(group)
    end
  end

  # Creating a record that exists but is (soft) deleted restores that record instead, because a
  # unique index would refuse a new one (e.g. answering a form question again, like v1).
  # The block gets the attributes of the create and returns the deleted record to restore, if any.
  class_attribute :deleted_record_finder, instance_writer: false

  def self.restores_deleted(&finder)
    self.deleted_record_finder = finder
  end

  # Reads (and the includes of any request) are limited to the policy scope. Updates and deletes
  # find any record and are authorized by the policy instead (update? / destroy?), like v1.
  def base_scope
    return model.all if %i[update destroy].include?(current_action)
    return model.none unless policy_scope_or_read_permission?

    Pundit.policy_scope!(context.pundit_user, model)&.all || model.none
  end

  def assign(assign_params, meta = nil, action_name = nil, model_instance: nil)
    if action_name == :create && model_instance.nil? && deleted_record_finder
      model_instance = @restored_record = instance_exec(assign_params, &deleted_record_finder)&.tap(&:restore)
    end
    super
  end

  # An update is authorized against the record before the changes, a create against the new record
  def assign_attributes(model_instance, attributes, meta = nil)
    creating = model_instance.new_record? || model_instance.equal?(@restored_record)
    authorize!(model_instance, :update?) unless creating
    super
    authorize!(model_instance, :create?) if creating
  end

  def delete(model_instance, meta = nil)
    authorize!(model_instance, :destroy?)
    super
  end

  delegate :current_user, to: :context

  # The group a record is published by, or else its author: public, like in v1 (author_name).
  # Loaded for a page at once by load_publishers, in a list of its own: Graphiti puts included
  # records in the association, without the ones hidden from this user.
  def publisher(record)
    publishers.fetch(record.id) { record.try(:group_id) ? record.group : record.author }
  end

  def load_publishers(records)
    return unless %i[index show].include?(current_action)

    with_group, without_group = records.partition { |record| record.try(:group_id) }
    remember_publishers(with_group, Group, :group_id)
    remember_publishers(without_group, User, :author_id)
  end

  def remember_publishers(records, model, foreign_key)
    found = model.where(id: records.map(&foreign_key)).index_by(&:id)
    records.each { |record| publishers[record.id] = found[record.public_send(foreign_key)] }
  end

  def publishers
    @publishers ||= {}
  end

  private

  # A policy without a Scope of its own (ApplicationPolicy::Scope#resolve returns everything) is
  # closed in v2: only who may read the model sees its records. v1 checked index? on every include
  # instead, so there such a scope stays open.
  def policy_scope_or_read_permission?
    scope_class = Pundit::PolicyFinder.new(model).scope!
    scope_class.instance_method(:resolve).owner != ApplicationPolicy::Scope ||
      current_user&.permission?(:read, model)
  end

  def authorize!(record, query)
    Pundit.authorize(context.pundit_user, record, query)
  end
end
