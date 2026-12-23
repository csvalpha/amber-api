class V2::Debit::MandateResource < V2::ApplicationResource
  attribute :start_date, :date
  attribute :end_date, :date
  attribute :iban, :string
  attribute :iban_holder, :string
  attribute :user_id, :integer, only: %i[writable filterable]

  belongs_to :user, resource: V2::UserResource

  searchable :iban, :iban_holder
end
