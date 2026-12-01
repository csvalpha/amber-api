# frozen_string_literal: true

class V1::ApplicationResource < Graphiti::Resource
  include MarkdownHelper

  extend Dsl

  self.adapter = Graphiti::Adapters::ActiveRecord
  self.abstract_class = true

  # Mirror the jsonapi-resources behaviour: nothing is writable or filterable
  # unless a resource explicitly opts in (the old `creatable_fields` whitelist).
  self.attributes_writable_by_default = false
  self.relationships_writable_by_default = false
  self.attributes_filterable_by_default = false

  # Apply Pundit scoping on index (same as the old `self.records`), also for
  # unauthenticated requests so public endpoints only list public records.
  def base_scope
    return self.class.model.all unless index_action?

    scope = Pundit.policy_scope!(current_user_or_application, self.class.model).all
    associations = self.class.linkage_associations
    associations.any? ? scope.preload(*associations) : scope
  end

  # Relationship linkage is translated into foreign keys by the controller
  # (see GraphitiCrud::Payload) instead of Graphiti sideposting, which would
  # also update the related records.
  def assign_attributes(model, attributes)
    keys = request_context.dig(:relationship_keys, self.class) || {}
    super(model, attributes.merge(keys))
  end

  # The controller passes a plain hash as Graphiti context
  # ({ user:, application:, action:, record: }). Graphiti exposes it as
  # `context`; `Graphiti.context` itself only holds { object:, namespace: }.
  def self.request_context
    context || {}
  end

  delegate :request_context, to: :class

  def index_action?
    request_context[:action].to_s == 'index'
  end

  def current_user
    request_context[:user]
  end

  def current_application
    request_context[:application]
  end

  def current_user_or_application
    current_user || current_application
  end

  # The record being created/updated. Writable guards are evaluated on a
  # fresh resource instance (without @object), so the controller stores the
  # target record in the context.
  def writing_record
    request_context[:record]
  end

  def read_permission?(model = @object)
    current_user&.permission?(:read, model) || false
  end

  def update_permission?(model = @object)
    current_user&.permission?(:update, model) || false
  end

  delegate :user_can_create_or_update?, to: :class

  delegate :update_permission?, to: :class, prefix: true

  # Readable guards receive the serialized record; Graphiti dispatches on
  # arity, so guard methods must take exactly one required argument.
  def authenticated_user?(_model)
    current_user.present?
  end

  def model_update_permission?(model)
    update_permission?(model)
  end

  # Class-level permission checks
  class << self
    def user_can_create_or_update?
      user = request_context[:user]
      user&.permission?(:create, model) || user&.permission?(:update, model) || false
    end

    def update_permission?
      request_context[:user]&.permission?(:update, model) || false
    end

    def read_permission?
      request_context[:user]&.permission?(:read, model) || false
    end
  end

  private

  def user_is_member_of_group?(model)
    return true unless model.group
    return true if current_user.permission?(:update, model)
    return false if current_user.current_group_member?(model.group)

    raise AmberError::NotMemberOfGroupError
  end
end
