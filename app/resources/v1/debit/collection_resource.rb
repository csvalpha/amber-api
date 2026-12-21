class V1::Debit::CollectionResource < V1::ApplicationResource
  attributes :name, :date, :import_file, :finalized_at, :pending_declaration_credits, :max_user_amount,
             :import_total, :capped_total, :carry_over_total, :sepa_file_count
  model_name 'Debit::Collection'
  model_hint model: User, resource: V1::UserResource

  has_one :author,  always_include_linkage_data: true
  has_many :transactions

  CAP_SUMMARY_FIELDS = %i[import_total capped_total carry_over_total sepa_file_count].freeze

  # The totals of everyone are only for the treasurer, members can read collections too
  def fetchable_fields
    fields = super - [:import_file]
    fields -= CAP_SUMMARY_FIELDS unless current_user&.permission?(:update, Debit::Collection)
    fields
  end

  def capped_total
    cap_summary[:capped_total]
  end

  def carry_over_total
    cap_summary[:carry_over_total]
  end

  def sepa_file_count
    cap_summary[:sepa_file_count]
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

    credits.map { |credit| serialize_credit(credit) }
  end

  # user_name: a member with only a negative declaration has no other line to take the name from
  def serialize_credit(credit)
    declaration = credit[:declaration]
    { declaration_id: declaration.id, user_id: declaration.user_id, user_name: declaration.user.full_name,
      description: declaration.description, amount: credit[:amount] }
  end

  # The UI sends null when the treasurer leaves the cap empty, which would override the column default
  def max_user_amount=(value)
    @model.max_user_amount = value.presence || CollectionCap::MAX_USER_AMOUNT
  end

  def self.creatable_fields(_context)
    %i[name date import_file max_user_amount]
  end

  def self.searchable_fields
    %i[name]
  end

  # Only columns can be sorted on, the computed fields would make the query fail
  def self.sortable_fields(context)
    super - CAP_SUMMARY_FIELDS - %i[pending_declaration_credits import_file]
  end

  before_create do
    @model.author_id = current_user.id
  end

  after_create do
    CollectionImportJob.perform_later(@model.import_file, @model, context[:user])
  end

  private

  def cap_summary
    @cap_summary ||= @model.cap_summary
  end
end
