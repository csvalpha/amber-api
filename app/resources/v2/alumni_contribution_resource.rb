class V2::AlumniContributionResource < V2::ApplicationResource
  attribute :sponsoring_amount, :big_decimal
  attribute :help_digtus, :boolean
  attribute :help_kring, :boolean
  attribute :help_vereniging, :boolean
  attribute :help_anders, :string
  # Set when creating (defaults to the current user), it can not move to another user afterwards
  attribute :user_id, :integer, only: %i[writable filterable], writable: :creating?

  belongs_to :user

  before_save(only: [:create]) do |contribution|
    contribution.user ||= current_user
  end

  def creating?(contribution)
    contribution.new_record?
  end
end
