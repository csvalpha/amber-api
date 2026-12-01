# frozen_string_literal: true

# Standard JSON:API CRUD actions backed by a Graphiti resource.
#
# Replaces what jsonapi-resources + jsonapi-authorization did for us:
# * Pundit authorization of every action (index?/show?/create?/update?/destroy?)
# * the `creatable_fields` whitelist and relationship handling (see
#   GraphitiCrud::Payload)
# * restoring soft-deleted records on re-create (see #find_record_to_recreate)
module GraphitiCrud
  extend ActiveSupport::Concern
  include Errors
  include Payload

  included do
    class_attribute :resource_class
  end

  class_methods do
    def graphiti_resource(klass)
      self.resource_class = klass
    end
  end

  def index
    authorize resource_model, :index?

    with_graphiti_context do
      render json: resource_class.all(graphiti_params).to_jsonapi
    end
  end

  def show
    with_graphiti_context do
      proxy = resource_class.find(graphiti_params)
      authorize proxy.data, :show?
      render json: proxy.to_jsonapi
    end
  end

  def create
    with_graphiti_context do
      authorize resource_model, :create?

      record = find_record_to_recreate
      record ? recreate_record(record) : create_record
    end
  end

  def update
    with_graphiti_context do
      record = find_record
      authorize record, :update?
      update_record(record, status: :ok)
    end
  end

  def destroy
    with_graphiti_context do
      record = find_record
      authorize record, :destroy?

      proxy = resource_class.find(id: record.id)
      proxy.destroy ? head(:no_content) : render_validation_errors(proxy.data)
    end
  end

  private

  def resource_model
    resource_class.model
  end

  def graphiti_context
    @graphiti_context ||= context.merge(action: action_name)
  end

  def with_graphiti_context(&)
    Graphiti.with_context(graphiti_context, action_name.to_sym, &)
  end

  def find_record
    scope = resource_model.respond_to?(:friendly) ? resource_model.friendly : resource_model
    scope.find(params[:id])
  end

  def create_record
    proxy = resource_class.build(sanitized_payload(record: nil))
    if proxy.save
      render json: proxy.to_jsonapi, status: :created
    else
      render_validation_errors(proxy.data)
    end
  end

  def update_record(record, status:)
    proxy = resource_class.find(sanitized_payload(record:))
    if proxy.update_attributes
      render json: proxy.to_jsonapi, status:
    else
      render_validation_errors(proxy.data)
    end
  end

  # Hook for resources whose records are unique per parent and soft-deleted
  # (form responses and answers). Return the soft-deleted record that the
  # create request would collide with; it is then restored and updated
  # instead of creating a duplicate.
  def find_record_to_recreate
    nil
  end

  def recreate_record(record)
    resource_model.transaction do
      record.restore
      update_record(record, status: :created)
      raise ActiveRecord::Rollback unless response.successful?
    end
  end
end
