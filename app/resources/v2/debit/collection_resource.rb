class V2::Debit::CollectionResource < V2::ApplicationResource
  attribute :name, :string
  attribute :date, :date
  attribute :import_file, :string, only: [:writable]
  attribute :finalized_at, :datetime, writable: false
  attribute :pending_declaration_credits, :array, only: [:readable] do
    @object.pending_declaration_credits.map do |credit|
      declaration = credit[:declaration]
      { declaration_id: declaration.id, user_id: declaration.user_id,
        description: declaration.description, amount: credit[:amount] }
    end
  end

  belongs_to :author, resource: V2::UserResource
  has_many :transactions, resource: V2::Debit::TransactionResource

  searchable :name

  sets_author

  after_save(only: [:create]) do |collection|
    CollectionImportJob.perform_later(collection.import_file, collection, current_user)
  end
end
