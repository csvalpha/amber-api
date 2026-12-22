class V2::Form::ClosedQuestionAnswerResource < V2::ApplicationResource
  attribute :response_id, :integer, only: %i[writable filterable]
  attribute :option_id, :integer, only: %i[writable filterable]

  belongs_to :response, resource: V2::Form::ResponseResource

  # An answer goes on your own response
  requires_own :response
  belongs_to :option, resource: V2::Form::ClosedQuestionOptionResource

  # A radio question has one answer per response, a checkbox question one per chosen option
  restores_deleted do |attributes|
    question = Form::ClosedQuestionOption.find_by(id: attributes[:option_id])&.question
    keys = if question&.radio_question?
             { response_id: attributes[:response_id], question_id: question.id }
           else
             attributes.slice(:response_id, :option_id)
           end
    Form::ClosedQuestionAnswer.only_deleted.find_by(keys)
  end
end
