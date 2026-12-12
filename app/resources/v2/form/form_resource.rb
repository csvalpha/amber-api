# The questions of a form can be sideposted: one POST creates the form with its questions and options.
class V2::Form::FormResource < V2::ApplicationResource
  attribute :respond_from, :datetime
  attribute :respond_until, :datetime
  attribute :amount_of_responses, :integer, only: [:readable] do
    @object.responses.completed.size
  end
  attribute :current_user_response_id, :integer, only: [:readable] do
    @resource.current_user_response(@object)&.id
  end
  attribute :current_user_response_completed, :boolean, only: [:readable] do
    @resource.current_user_response(@object)&.completed
  end
  attribute :group_id, :integer, only: %i[writable filterable]

  belongs_to :author, resource: V2::UserResource
  belongs_to :group, resource: V2::GroupResource
  has_many :responses, resource: V2::Form::ResponseResource
  has_many :open_questions, resource: V2::Form::OpenQuestionResource, writable: true
  has_many :closed_questions, resource: V2::Form::ClosedQuestionResource, writable: true

  sets_author

  def current_user_response(form)
    return unless current_user

    form.responses.find_by(user_id: current_user.id)
  end
end
