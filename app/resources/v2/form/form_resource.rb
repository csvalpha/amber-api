# The questions of a form can be sideposted: one POST creates the form with its questions and options.
class V2::Form::FormResource < V2::ApplicationResource
  attribute :respond_from, :datetime
  attribute :respond_until, :datetime
  attribute :amount_of_responses, :integer, only: [:readable] do
    @resource.completed_response_count(@object)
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
  # The members of the group own the form (Form::Form#owners), so only they may choose it. An author
  # who left the group may still edit the form, like v1.
  requires_group_membership on_change: true

  def resolve(scope)
    super.tap { |forms| remember_responses(forms) }
  end

  def completed_response_count(form)
    remember_responses([form]) unless response_counts.key?(form.id)
    response_counts[form.id]
  end

  def current_user_response(form)
    remember_responses([form]) unless user_responses.key?(form.id)
    user_responses[form.id]
  end

  private

  def response_counts
    @response_counts ||= {}
  end

  def user_responses
    @user_responses ||= {}
  end

  # The response counts and the responses of the current user, for a page of forms at once
  def remember_responses(forms)
    ids = forms.map(&:id)
    counts = Form::Response.completed.where(form_id: ids).group(:form_id).count
    response_counts.merge!(ids.index_with { |id| counts.fetch(id, 0) })
    own = own_responses(ids)
    user_responses.merge!(ids.index_with { |id| own[id] })
  end

  def own_responses(form_ids)
    return {} unless current_user

    Form::Response.where(form_id: form_ids, user_id: current_user.id).index_by(&:form_id)
  end
end
