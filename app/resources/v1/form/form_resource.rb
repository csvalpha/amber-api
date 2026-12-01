# frozen_string_literal: true

class V1::Form::FormResource < V1::ApplicationResource
  self.model = Form::Form

  with_timestamps

  attribute :respond_from, :datetime, writable: true
  attribute :respond_until, :datetime, writable: true
  attribute :amount_of_responses, :integer, writable: false do
    @object.responses.completed.size
  end
  attribute :current_user_response_id, :integer, writable: false do
    current_user_response(@object)&.id
  end
  attribute :current_user_response_completed, :boolean, writable: false do
    current_user_response(@object)&.completed
  end

  has_many :responses, resource: V1::Form::ResponseResource, always_include_resource_ids: true
  has_many :open_questions, resource: V1::Form::OpenQuestionResource, always_include_resource_ids: true
  has_many :closed_questions, resource: V1::Form::ClosedQuestionResource, always_include_resource_ids: true

  before_save only: [:create] do |model|
    model.author_id = current_user.id
  end

  def base_scope
    scope = super
    scope = scope.includes(:responses, :open_questions, :closed_questions) if index_action?
    scope
  end

  private

  # Attribute blocks run in the serializer, so the form is passed in
  def current_user_response(form)
    return unless current_user

    form.responses.find_by(user_id: current_user.id)
  end
end
