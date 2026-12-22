class V2::AlumniContributionResource < V2::ApplicationResource
  attribute :sponsoring_amount, :big_decimal
  attribute :help_digtus, :boolean
  attribute :help_kring, :boolean
  attribute :help_vereniging, :boolean
  attribute :help_anders, :string
  # Set when creating (defaults to the current user), it can not move to another user afterwards
  attribute :user_id, :integer, only: %i[writable filterable], writable: :creating?

  belongs_to :user

  # A contribution is your own: only who may update all contributions creates one for someone else
  before_save(only: [:create]) do |contribution|
    contribution.user ||= current_user
    next if contribution.user == current_user || current_user&.permission?(:update, AlumniContribution)

    raise Pundit::NotAuthorizedError
  end

  def creating?(contribution)
    contribution.new_record?
  end
end
