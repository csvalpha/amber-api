module V1::Debit
  class CollectionsController < V1::ApplicationController
    include CollectionActions

    private

    def set_model
      @model = model_class.find(params[:id])
    rescue ActiveRecord::RecordNotFound
      head :not_found
    end

    def render_model_errors(model)
      resource = V1::Debit::CollectionResource.new(model, {})
      errors = JSONAPI::Exceptions::ValidationErrors.new(resource).errors
      render json: JSONAPI::ErrorsOperationResult.new(422, errors), status: :unprocessable_entity
    end
  end
end
