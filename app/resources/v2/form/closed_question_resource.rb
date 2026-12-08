class V2::Form::ClosedQuestionResource < V2::ApplicationResource
  attribute :question, :string
  attribute :field_type, :string
  attribute :required, :boolean
  attribute :position, :integer
  attribute :form_id, :integer, only: %i[writable filterable]

  belongs_to :form, resource: V2::Form::FormResource
  has_many :options, resource: V2::Form::ClosedQuestionOptionResource, foreign_key: :question_id, writable: true
end
