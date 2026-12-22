class V2::Debit::CollectionResource < V2::ApplicationResource
  attribute :name, :string
  attribute :date, :date
  attribute :import_file, :string, only: [:writable]
  attribute :finalized_at, :datetime, writable: false
  # The UI sends null when the treasurer leaves the cap empty, see the before_save below
  attribute :max_user_amount, :big_decimal

  # The totals of everyone are only for the treasurer, members can read collections too.
  # They are computed, so they can not be sorted on.
  attribute :import_total, :big_decimal, only: [:readable], readable: :treasurer? do
    @resource.import_total(@object)
  end
  %i[capped_total carry_over_total sepa_file_count].each do |total|
    type = total == :sepa_file_count ? :integer : :big_decimal
    attribute total, type, only: [:readable], readable: :treasurer? do
      @resource.cap_summary(@object)[total]
    end
  end

  # The credits are calculated for all users (finalize! needs that), but like Debit::TransactionPolicy::Scope
  # only users who can read all transactions see everyone's, others only their own.
  # Doorkeeper applications have no user and get none.
  attribute :pending_declaration_credits, :array, only: [:readable] do
    @resource.visible_pending_declaration_credits(@object)
  end

  belongs_to :author, resource: V2::UserResource
  has_many :transactions, resource: V2::Debit::TransactionResource

  searchable :name

  sets_author

  before_save do |collection|
    collection.max_user_amount ||= CollectionCap::MAX_USER_AMOUNT
  end

  after_save(only: [:create]) do |collection|
    CollectionImportJob.perform_later(collection.import_file, collection, current_user)
  end

  def treasurer?
    current_user&.permission?(:update, Debit::Collection) || false
  end

  # The totals of a page of collections at once, for the treasurer (only reads: a write changes them)
  def resolve(scope)
    super.tap { |collections| remember_totals(collections) if treasurer? && %i[index show].include?(current_action) }
  end

  def import_total(collection)
    import_totals.fetch(collection.id) { collection.import_total }
  end

  def cap_summary(collection)
    cap_summaries[collection.id] ||= collection.cap_summary
  end

  # Only the current collection has pending credits (DeclarationSettlement#pending_declaration_credits)
  def visible_pending_declaration_credits(collection)
    return [] unless current_user && collection.id == current_collection_id

    credits = collection.pending_declaration_credits
    unless current_user.permission?(:read, Debit::Transaction)
      credits = credits.select { |credit| credit[:declaration].user_id == current_user.id }
    end

    credits.map { |credit| serialize_credit(credit) }
  end

  private

  def import_totals
    @import_totals ||= {}
  end

  def cap_summaries
    @cap_summaries ||= {}
  end

  def current_collection_id
    return @current_collection_id if defined?(@current_collection_id)

    @current_collection_id = Debit::Collection.current&.id
  end

  def remember_totals(collections)
    ids = collections.map(&:id)
    totals = Debit::Transaction.where(collection_id: ids, declaration_id: nil, carried_over_at: nil)
                               .group(:collection_id).sum(:amount)
    import_totals.merge!(ids.index_with { |id| totals.fetch(id, 0) })
    cap_summaries.merge!(Debit::Collection.recorded_cap_summaries(collections.select(&:finalized?)))
  end

  # user_name: a member with only a negative declaration has no other line to take the name from
  def serialize_credit(credit)
    declaration = credit[:declaration]
    { declaration_id: declaration.id, user_id: declaration.user_id, user_name: declaration.user.full_name,
      description: declaration.description, amount: credit[:amount] }
  end
end
