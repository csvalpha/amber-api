# frozen_string_literal: true

class V1::Form::ClosedQuestionAnswerResource < V1::ApplicationResource
  self.model = Form::ClosedQuestionAnswer

  with_timestamps

  belongs_to :response, resource: V1::Form::ResponseResource, writable: true
  belongs_to :option, resource: V1::Form::ClosedQuestionOptionResource, writable: true
end
