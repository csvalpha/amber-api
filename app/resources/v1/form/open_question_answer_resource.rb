# frozen_string_literal: true

class V1::Form::OpenQuestionAnswerResource < V1::ApplicationResource
  self.model = Form::OpenQuestionAnswer

  with_timestamps

  attribute :answer, :string, writable: true

  belongs_to :response, resource: V1::Form::ResponseResource, writable: true
  belongs_to :question, resource: V1::Form::OpenQuestionResource, writable: true
end
