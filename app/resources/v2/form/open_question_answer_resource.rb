class V2::Form::OpenQuestionAnswerResource < V2::ApplicationResource
  attribute :answer, :string
  attribute :response_id, :integer, only: %i[writable filterable]
  attribute :question_id, :integer, only: %i[writable filterable]

  belongs_to :response, resource: V2::Form::ResponseResource

  # An answer goes on your own response
  requires_own :response
  belongs_to :question, resource: V2::Form::OpenQuestionResource

  restores_deleted do |attributes|
    Form::OpenQuestionAnswer.only_deleted.find_by(attributes.slice(:response_id, :question_id))
  end
end
