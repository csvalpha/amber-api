# frozen_string_literal: true

class V1::Form::ClosedQuestionOptionResource < V1::ApplicationResource
  self.model = Form::ClosedQuestionOption

  with_timestamps

  attribute :option, :string, writable: true
  attribute :position, :integer, writable: true

  belongs_to :question, resource: V1::Form::ClosedQuestionResource, writable: true
  has_many :answers, resource: V1::Form::ClosedQuestionAnswerResource, always_include_resource_ids: true

  def base_scope
    scope = super
    scope = scope.includes(:answers) if index_action?
    scope
  end
end
