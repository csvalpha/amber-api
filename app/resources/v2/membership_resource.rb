class V2::MembershipResource < V2::ApplicationResource
  attribute :start_date, :date
  attribute :end_date, :date
  attribute :function, :string
  attribute :user_id, :integer, only: %i[writable filterable]
  attribute :group_id, :integer, only: %i[writable filterable]

  belongs_to :user
  belongs_to :group

  before_save do |membership|
    membership.start_date ||= Date.current
  end
end
