class V1::Debit::CollectionResource < V1::ApplicationResource
  attributes :name, :date, :import_file, :finalized_at, :pending_declaration_credits
  model_name 'Debit::Collection'
  model_hint model: User, resource: V1::UserResource

  has_one :author,  always_include_linkage_data: true
  has_many :transactions

  def fetchable_fields
    super - [:import_file]
  end

  # The credits are calculated for all users (finalize! needs that), but like Debit::TransactionPolicy::Scope
  # only users who can read all transactions see everyone's, others only their own.
  # Doorkeeper applications have no user and get none.
  def pending_declaration_credits
    return [] unless current_user

    credits = @model.pending_declaration_credits
    unless current_user.permission?(:read, Debit::Transaction)
      credits = credits.select { |credit| credit[:declaration].user_id == current_user.id }
    end

    credits.map do |credit|
      declaration = credit[:declaration]
      { declaration_id: declaration.id, user_id: declaration.user_id,
        description: declaration.description, amount: credit[:amount] }
    end
  end

  def self.creatable_fields(_context)
    %i[name date import_file]
  end

  def self.searchable_fields
    %i[name]
  end

  before_create do
    @model.author_id = current_user.id
  end

  after_create do
    CollectionImportJob.perform_later(@model.import_file, @model, context[:user])
  end
end
