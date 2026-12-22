class V2::DeclarationResource < V2::ApplicationResource
  attribute :amount, :big_decimal
  attribute :description, :string
  attribute :purchase_date, :date
  # The receipt is private, it is served by V2::DeclarationsController#receipt after authorization
  attribute :receipt, :string, only: [:writable]
  attribute :has_receipt, :boolean, only: [:readable] do
    @object.receipt.present?
  end
  attribute :missing_receipt_reason, :string
  attribute :remarks, :string
  flag_attribute :paid_by_alpha
  attribute :status, :string, writable: false, filterable: true
  attribute :rejection_reason, :string, writable: false
  attribute :include_in_next_collection, :boolean, writable: :treasurer_update?, filterable: true
  attribute :approved_at, :datetime, writable: false
  attribute :paid_amount, :big_decimal, only: [:readable] do
    @resource.paid_amount(@object)
  end
  attribute :open_amount, :big_decimal, only: [:readable] do
    @object.open_amount(@resource.paid_amount(@object))
  end
  attribute :pdf_uploaded_at, :datetime, writable: false
  # The UI can not read Content-Disposition (not exposed via CORS), so it gets the name here
  attribute :pdf_filename, :string, only: [:readable] do
    DeclarationPdf.new(@object).filename if @object.approved_at.present?
  end
  attribute :manually_paid_amount, :big_decimal, writable: false
  attribute :manually_paid_at, :datetime, writable: false
  # The booking is for the treasurer's administration, members do not see it
  attribute :booking_number, :string, readable: :booking_visible?, sortable: :booking_visible?, writable: false
  attribute :booked_at, :datetime, readable: :booking_visible?, sortable: :booking_visible?, writable: false
  # The treasurer can declare for another member (e.g. someone who can not log in),
  # the member of a declaration never changes afterwards
  attribute :user_id, :integer, only: %i[writable filterable], writable: :treasurer_create?
  attribute :group_id, :integer, only: %i[writable filterable]

  belongs_to :user
  belongs_to :approved_by, resource: V2::UserResource
  belongs_to :manually_paid_by, resource: V2::UserResource
  belongs_to :booked_by, resource: V2::UserResource, readable: :booking_visible?
  belongs_to :group
  has_many :transactions, resource: V2::Debit::TransactionResource

  # The treasurer can also find a declaration by its booking number, members do not see it
  filter :search, :string, single: true do
    eq do |scope, value|
      fields = %i[description]
      fields << :booking_number if booking_visible?
      V2::ApplicationResource.search(scope, fields, value)
    end
  end

  # e.g. filter[booked]=false for the declarations the treasurer still has to book
  # Members do not see the booking, so for them the filter changes nothing
  filter :booked, :boolean, single: true do
    eq do |scope, booked|
      next scope unless booking_visible?

      booked ? scope.where.not(booked_at: nil) : scope.where(booked_at: nil)
    end
  end

  # e.g. filter[fiscal_year]=2025 for 1 August 2025 up to and including 31 July 2026
  # (no declarations in a year the database can not store as a date)
  filter :fiscal_year, :integer, single: true do
    eq { |scope, year| year.between?(1900, 9999) ? scope.in_fiscal_year(year) : scope.none }
  end

  before_save(only: [:create]) do |declaration|
    declaration.user ||= current_user
  end

  after_destroy do |declaration|
    unless declaration.user_id == current_user.id
      DeclarationMailer.deleted_email(declaration.user, declaration.description, declaration.amount,
                                      current_user).deliver_later
    end
  end

  # pdf_filename (of approved declarations) contains the name of the member, so those members are loaded at once.
  # The paid amounts of a page are summed in one query (only reads: a write changes them).
  def resolve(scope)
    super.tap do |declarations|
      approved = declarations.select(&:approved_at)
      ActiveRecord::Associations::Preloader.new(records: approved, associations: :user).call if approved.many?
      remember_transaction_totals(declarations.map(&:id)) if reading?
    end
  end

  def paid_amount(declaration)
    declaration.paid_amount(transaction_totals.fetch(declaration.id) { declaration.transactions.sum(:amount) })
  end

  def booking_visible?
    current_user&.permission?(:read, Declaration) || false
  end

  def treasurer_create?(declaration)
    declaration.new_record? && treasurer?
  end

  # Only the treasurer decides whether an existing declaration goes into the next collection
  def treasurer_update?(declaration)
    declaration.persisted? && treasurer?
  end

  private

  def transaction_totals
    @transaction_totals ||= {}
  end

  def remember_transaction_totals(ids)
    totals = Debit::Transaction.where(declaration_id: ids).group(:declaration_id).sum(:amount)
    transaction_totals.merge!(ids.index_with { |id| totals.fetch(id, 0) })
  end

  def treasurer?
    current_user&.permission?(:update, Declaration) || false
  end
end
