# frozen_string_literal: true

class V1::Debit::TransactionResource < V1::ApplicationResource
  self.model = Debit::Transaction

  with_timestamps

  attribute :description, :string, writable: true
  attribute :amount, :float, writable: true

  belongs_to :collection, resource: V1::Debit::CollectionResource, writable: true
  belongs_to :user, resource: V1::UserResource, writable: true

  filter :collection, :integer

  searchable_fields :description
end
