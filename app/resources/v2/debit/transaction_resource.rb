class V2::Debit::TransactionResource < V2::ApplicationResource
  attribute :description, :string
  attribute :amount, :big_decimal
  attribute :user_id, :integer, only: %i[writable filterable]
  attribute :collection_id, :integer, only: %i[writable filterable]
  attribute :declaration_id, :integer, only: [:filterable]

  belongs_to :collection, resource: V2::Debit::CollectionResource
  belongs_to :user, resource: V2::UserResource
  belongs_to :declaration, resource: V2::DeclarationResource

  searchable :description
end
