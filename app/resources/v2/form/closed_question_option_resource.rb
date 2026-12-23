class V2::Form::ClosedQuestionOptionResource < V2::ApplicationResource
  attribute :option, :string
  attribute :position, :integer
  attribute :question_id, :integer, only: %i[writable filterable]

  belongs_to :question, resource: V2::Form::ClosedQuestionResource
  has_many :answers, resource: V2::Form::ClosedQuestionAnswerResource, foreign_key: :option_id
end
