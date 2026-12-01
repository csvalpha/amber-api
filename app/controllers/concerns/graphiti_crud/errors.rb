# frozen_string_literal: true

module GraphitiCrud
  # JSON:API error responses for the Graphiti CRUD actions.
  module Errors
    extend ActiveSupport::Concern

    included do
      rescue_from Graphiti::Errors::RecordNotFound, with: :graphiti_record_not_found
      rescue_from ActiveRecord::RecordNotFound, with: :graphiti_record_not_found
      rescue_from Graphiti::Errors::InvalidRequest, with: :graphiti_invalid_request
    end

    private

    def render_validation_errors(model)
      errors = model.errors.map do |error|
        { title: error.full_message, detail: error.full_message, code: error.type.to_s, status: '422',
          source: { pointer: "/data/attributes/#{error.attribute}" } }
      end
      render json: { errors: }, status: :unprocessable_entity
    end

    def graphiti_record_not_found
      head :not_found
    end

    # Invalid filters/sorts on reads are a 400, invalid payloads a 422
    def graphiti_invalid_request(error)
      status = %w[index show].include?(action_name) ? :bad_request : :unprocessable_entity
      code = Rack::Utils.status_code(status).to_s
      errors = error.errors.messages.flat_map do |attribute, messages|
        messages.map do |message|
          { title: message, detail: "#{attribute} #{message}", status: code,
            source: { pointer: "/#{attribute.to_s.tr('.', '/')}" } }
        end
      end
      render json: { errors: }, status:
    end

    def invalid_request_error(attribute, code, message)
      errors = Graphiti::Util::SimpleErrors.new({})
      errors.add(attribute, code, message:)
      Graphiti::Errors::InvalidRequest.new(errors)
    end
  end
end
