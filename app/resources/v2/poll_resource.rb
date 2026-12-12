class V2::PollResource < V2::ApplicationResource
  attribute :form_id, :integer, only: %i[writable filterable]

  belongs_to :form, resource: V2::Form::FormResource
  belongs_to :author, resource: V2::UserResource

  # A poll has no text of its own, so it is searched on the questions of its form
  filter :search, :string, single: true do
    eq do |scope, value|
      scope.joins(form: :closed_questions).where('form_closed_questions.question ILIKE ?', "%#{value}%")
    end
  end

  sets_author
end
