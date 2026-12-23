# Base controller of the Graphiti (v2) API. The CRUD actions are generic: each controller
# serves the resource named after it (V2::Forum::ThreadsController serves V2::Forum::ThreadResource).
#
# Authorization:
# - index and show are authorized here with the Pundit policy (index? / show?)
# - which records are visible comes from the policy scope in V2::ApplicationResource#base_scope
# - create, update and destroy are authorized in V2::ApplicationResource, so sideposted records are too
class V2::ApplicationController < ActionController::API
  include Graphiti::Rails::Controller
  include ApiAuthentication
  include V2::PayloadNormalization

  # The API only speaks JSON:API, so Graphiti renders its errors as JSON:API whatever the Accept header says
  before_action { request.format = :jsonapi }
  before_action :doorkeeper_authorize!
  include V2::RelationshipFilterGuard
  include V2::RequestGuards
  include V2::QueryGuards

  rescue_from Graphiti::Errors::InvalidRequest, with: :invalid_request
  # Graphiti maps most of its request errors to a 400, but not a filter value of the wrong type
  rescue_from Graphiti::Errors::TypecastFailed, with: :invalid_filter_value
  # Request errors Graphiti raises without a status of its own (V2::RequestGuards refuses most first)
  rescue_from Graphiti::Errors::SingularFilter, Graphiti::Errors::StatNotFound, Graphiti::Errors::UndefinedIDLookup,
              with: :bad_request
  rescue_from Pundit::NotAuthorizedError, with: :forbidden
  rescue_from ActiveRecord::RecordNotFound, Graphiti::Errors::RecordNotFound, with: :not_found
  rescue_from AmberError::NotMemberOfGroupError, with: :not_member_of_group

  def index
    authorize resource_class.model, :index?
    render jsonapi: resource_class.all(params)
  end

  def show
    record = resource_class.find(params)
    authorize record.data, :show?
    render jsonapi: record
  end

  def create
    normalize_payload
    record = resource_class.build(params)

    if record.save
      render jsonapi: record, status: :created
    else
      render jsonapi_errors: record
    end
  end

  def update
    normalize_payload
    record = resource_class.find(params)

    if record.update_attributes
      render jsonapi: record
    else
      render jsonapi_errors: record
    end
  end

  def destroy
    record = resource_class.find(params)

    if record.destroy
      head :no_content
    else
      render jsonapi_errors: record
    end
  end

  private

  def resource_class
    @resource_class ||= "#{controller_path.singularize.camelize}Resource".constantize
  end

  # For the custom member actions, which do not go through Graphiti
  def set_model
    @model = resource_class.model.find(params[:id])
  end

  def render_error(status:, title:, detail: title, pointer: nil)
    error = { status: Rack::Utils.status_code(status).to_s, title:, detail: }
    error[:source] = { pointer: } if pointer
    render json: { errors: [error] }, status:, content_type: Mime[:jsonapi]
  end

  def render_model_errors(model)
    errors = model.errors.map do |error|
      { status: '422', title: 'Validation Error', detail: error.full_message,
        source: { pointer: "/data/attributes/#{error.attribute}" } }
    end
    render json: { errors: }, status: :unprocessable_entity, content_type: Mime[:jsonapi]
  end

  # A value of the wrong type in a write (e.g. an invalid date) is reported like a validation error,
  # so amber-ui shows it on the form field. Other invalid requests (a bad filter, page) are a 400.
  def invalid_request(exception)
    errors = Graphiti::ErrorSerializers::InvalidRequest.new(exception.errors).errors
    status = invalid_value?(errors) ? :unprocessable_entity : :bad_request
    errors.each do |error|
      error[:status] = Rack::Utils.status_code(status).to_s
      # JSON:API pointers start with a slash, ember-data maps '/data/attributes/<name>' to the field
      error[:source][:pointer] = "/#{error[:source][:pointer].delete_prefix('/')}"
    end
    render json: { errors: }, status:, content_type: Mime[:jsonapi]
  end

  def invalid_value?(errors)
    %w[create update].include?(action_name) && errors.all? { |error| error.dig(:meta, :code) == :type_error }
  end

  def invalid_filter_value(exception)
    render_error(status: :bad_request, title: 'Invalid filter value',
                 detail: "#{exception.name} must be a valid #{exception.type_name}")
  end

  def bad_request(exception)
    render_error(status: :bad_request, title: 'Invalid request', detail: exception.message.squish)
  end

  def forbidden
    render_error(status: :forbidden, title: 'Forbidden')
  end

  def not_found
    render_error(status: :not_found, title: 'Not Found')
  end

  def not_member_of_group(exception)
    render_error(status: :unprocessable_entity, title: 'User is not a member of group',
                 pointer: "/data/relationships/#{exception.relationship}")
  end
end
