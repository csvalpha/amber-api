# Refuses requests the v2 API can not answer correctly, with a 400 (or a 409) instead of a wrong
# answer or a 500 (the query parameters are checked by V2::QueryGuards):
# - an id in the body that is not the id in the URL (Graphiti would change the record of the body)
# - a write body that is not a JSON:API object
# - a null byte anywhere (the database refuses it)
# `?paginate=false` (Graphiti's switch to return everything) is ignored.
module V2::RequestGuards
  extend ActiveSupport::Concern

  included do
    before_action :reject_null_bytes
    before_action { params.delete(:paginate) }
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
      relationships.values.all? { |relationship| relationship.is_a?(ActionController::Parameters) && linkage?(relationship) }
  end

  # data of a relationship: nothing, one record or a list of records
  def linkage?(relationship)
    data = relationship[:data]
    data.nil? || data.is_a?(ActionController::Parameters) || (data.is_a?(Array) && data.all?(ActionController::Parameters))
  end

  # Graphiti finds the record by the id in the body, so a different id would change another record
  # than the one in the URL (and checks such as the old password would look at the wrong user)
  def reject_id_mismatch
    data = params[:data]
    return unless data.is_a?(ActionController::Parameters) && data.key?(:id)
    return if data[:id].to_s == params[:id].to_s

    render_error(status: :conflict, title: 'Conflict', detail: 'The id in the body does not match the id in the URL')
  end
end
