# frozen_string_literal: true

class V1::Form::ResponseResource < V1::ApplicationResource
  self.model = Form::Response

  with_timestamps

  attribute :completed, :boolean

  belongs_to :user, resource: V1::UserResource
  belongs_to :form, resource: V1::Form::FormResource, writable: true
  has_many :open_question_answers, resource: V1::Form::OpenQuestionAnswerResource, always_include_resource_ids: true
  has_many :closed_question_answers, resource: V1::Form::ClosedQuestionAnswerResource, always_include_resource_ids: true

  def base_scope
    scope = super
    scope = scope.includes(:open_question_answers, :closed_question_answers) if index_action?
    scope
  end

  before_save only: [:create] do |model|
    model.user_id = current_user.id
  end
end
