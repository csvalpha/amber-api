class V1::DeclarationsController < V1::ApplicationController
  include DeclarationActions

  private

  def render_model_errors(model)
    resource = V1::DeclarationResource.new(model, context)
    errors = JSONAPI::Exceptions::ValidationErrors.new(resource).errors
    render json: JSONAPI::ErrorsOperationResult.new(422, errors), status: :unprocessable_entity
  end
end
