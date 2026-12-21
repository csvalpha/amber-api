class V1::Debit::TransactionResource < V1::ApplicationResource
  attributes :description, :amount
  model_name 'Debit::Transaction'

  has_one :collection
  has_one :user, always_include_linkage_data: true
  has_one :declaration

  filter :collection
  filter :declaration
  filter :user

  def self.creatable_fields(_context)
    %i[user collection description amount]
  end

  def self.searchable_fields
    %i[description]
  end
end
