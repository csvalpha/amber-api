class V2::Form::ResponseResource < V2::ApplicationResource
  flag_attribute :completed, writable: false
  attribute :form_id, :integer, only: %i[writable filterable]
  attribute :user_id, :integer, only: [:filterable]

  belongs_to :user, resource: V2::UserResource
  belongs_to :form, resource: V2::Form::FormResource
  has_many :open_question_answers, resource: V2::Form::OpenQuestionAnswerResource
  has_many :closed_question_answers, resource: V2::Form::ClosedQuestionAnswerResource

  restores_deleted do |attributes|
    Form::Response.only_deleted.find_by(user: current_user, form_id: attributes[:form_id])
  end

  sets_author :user
end
