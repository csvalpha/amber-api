class V1::DeclarationResource < V1::ApplicationResource
  attributes :amount, :description, :purchase_date, :receipt, :missing_receipt_reason,
             :status, :rejection_reason, :include_in_next_collection, :approved_at,
             :paid_amount, :open_amount, :has_receipt, :pdf_uploaded_at, :pdf_filename,
             :manually_paid_amount, :manually_paid_at, :remarks, :paid_by_alpha,
             :booking_number, :booked_at

  has_one :user, always_include_linkage_data: true
  has_one :approved_by, class_name: 'User', always_include_linkage_data: true
  has_one :manually_paid_by, class_name: 'User', always_include_linkage_data: true
  has_one :booked_by, class_name: 'User', always_include_linkage_data: true
  has_one :group, always_include_linkage_data: true
  has_many :transactions, class_name: 'Debit::Transaction'

  filter :status
  filter :user
  filter :include_in_next_collection
  # e.g. filter[booked]=false for the declarations the treasurer still has to book
  # Members do not see the booking, so for them the filter changes nothing
  filter :booked, apply: lambda { |records, value, options|
    next records unless options[:context][:user]&.permission?(:read, Declaration)

    booked = ActiveModel::Type::Boolean.new.cast(value.first)
    booked ? records.where.not(booked_at: nil) : records.where(booked_at: nil)
  }
  # e.g. filter[fiscal_year]=2025 for 1 August 2025 up to and including 31 July 2026
  filter :fiscal_year, apply: lambda { |records, value, _options|
    year = Integer(value.first, exception: false)
    year ? records.in_fiscal_year(year) : records.none
  }

  BOOKING_FIELDS = %i[booking_number booked_at booked_by].freeze

  # The receipt is private, it is served by DeclarationsController#receipt after authorization.
  # The booking is for the treasurer's administration, members do not see it.
  def fetchable_fields
    fields = super - [:receipt]
    fields -= BOOKING_FIELDS unless booking_visible?
    fields
  end

  delegate :paid_amount, to: :@model

  delegate :open_amount, to: :@model

  # The relationship endpoints (/relationships/booked_by and /booked_by) skip fetchable_fields
  def booked_by_id
    @model.booked_by_id if booking_visible?
  end

  # The serializer passes options when booked_by is included
  def booked_by(_options = {})
    V1::UserResource.new(@model.booked_by, context) if booking_visible? && @model.booked_by
  end

  def booking_visible?
    current_user&.permission?(:read, Declaration) || false
  end

  def has_receipt # rubocop:disable Naming/PredicatePrefix
    @model.receipt.present?
  end

  # The UI can not read Content-Disposition (not exposed via CORS), so it gets the name here
  def pdf_filename
    DeclarationPdf.new(@model).filename if @model.approved_at.present?
  end

  CONTENT_FIELDS = %i[amount description purchase_date receipt missing_receipt_reason group remarks
                      paid_by_alpha].freeze

  # The treasurer can declare for another member, e.g. for someone who can not log in
  def self.creatable_fields(context)
    fields = CONTENT_FIELDS
    fields += %i[user] if treasurer?(context)
    fields
  end

  # The member of a declaration never changes
  def self.updatable_fields(context)
    fields = CONTENT_FIELDS
    fields += %i[include_in_next_collection] if treasurer?(context)
    fields
  end

  def self.treasurer?(context)
    context[:user]&.permission?(:update, Declaration) || false
  end

  def self.searchable_fields
    %i[description]
  end

  # The treasurer can also find a declaration by its booking number, members do not see it
  def self.apply_filter(records, filter, value, options)
    return super unless filter == :search && options[:context][:user]&.permission?(:read, Declaration)

    search(records, value, searchable_fields + %i[booking_number])
  end

  before_create do
    @model.user_id ||= current_user.id
  end

  after_remove do
    unless @model.user_id == current_user.id
      DeclarationMailer.deleted_email(@model.user, @model.description, @model.amount,
                                      current_user).deliver_later
    end
  end
end
