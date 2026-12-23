class Declaration < ApplicationRecord
  STATUSES = %w[pending approved partially_paid paid rejected].freeze
  # Fields that end up on the PDF; changing one of them on an approved declaration regenerates the PDF
  CONTENT_FIELDS = %w[amount description purchase_date receipt missing_receipt_reason group_id remarks
                      paid_by_alpha_at].freeze
  LOCKED_STATUSES = %w[partially_paid paid rejected].freeze

  has_paper_trail
  mount_base64_uploader :receipt, ReceiptUploader

  belongs_to :user
  belongs_to :approved_by, class_name: 'User', optional: true
  belongs_to :manually_paid_by, class_name: 'User', optional: true
  belongs_to :booked_by, class_name: 'User', optional: true
  # The committee the costs are for, only groups that allow declarations (see Group)
  belongs_to :group, optional: true
  has_many :transactions, class_name: 'Debit::Transaction', dependent: :restrict_with_error

  enum :status, STATUSES.index_with(&:itself), validate: true

  # Paid with Alpha's money or card: approving it settles it, there is nothing to pay back
  timestamp_flag :paid_by_alpha

  # A negative amount is what the member owes Alpha (e.g. a refund or something of Alpha's they sold)
  validates :amount, presence: true, numericality: { other_than: 0 }
  validates :description, presence: true, length: { maximum: 255 }
  validates :purchase_date, presence: true
  validates_date :purchase_date, on_or_before: :today, allow_nil: true
  validates :missing_receipt_reason, length: { maximum: 1000 }
  validates :remarks, length: { maximum: 1000 }
  validates :booking_number, length: { maximum: 50 }
  validates :rejection_reason, presence: true, if: :rejected?
  validate :receipt_or_missing_receipt_reason
  validate :amount_not_below_paid_amount, if: :persisted?
  validate :locked_fields_unchanged, on: :update
  validate :group_allows_declarations, if: :group_id_changed?
  validate :paid_by_alpha_unchanged_once_handled, on: :update

  scope :settleable, -> { where(status: %w[approved partially_paid], include_in_next_collection: true) }
  # The fiscal year runs from 1 August to 31 July, e.g. 2025 is 2025/2026
  scope :in_fiscal_year, ->(year) { where(purchase_date: FiscalYear.dates(year)) }

  after_commit :enqueue_pdf_upload, on: %i[create update], if: :pdf_outdated?

  # The fiscal year of the purchase, like in_fiscal_year: a purchase in July 2027 is in 2026 (2026/2027)
  def fiscal_year
    FiscalYear.of(purchase_date)
  end

  # Settled on collections plus what the treasurer paid out by hand (e.g. a bank transfer).
  # The sum of the transactions can be given, for a list of declarations (V2::DeclarationResource).
  def paid_amount(transaction_total = transactions.sum(:amount))
    manually_paid_amount - transaction_total
  end

  def settleable?
    approved? || partially_paid?
  end

  def open_amount(paid = paid_amount)
    paid_by_alpha? ? 0 : amount - paid
  end

  # A declaration paid by Alpha is settled right away, so it needs no mandate to pay back on
  def approve!(approver)
    approval = { approved_by: approver, approved_at: Time.zone.now }
    return update(approval.merge(status: :paid, include_in_next_collection: false)) if paid_by_alpha?

    unless user.mandates.active.exists?
      errors.add(:user, 'heeft geen actief incassomandaat')
      return false
    end

    update(approval.merge(status: :approved, include_in_next_collection: true))
  end

  def reject!(reason)
    update(status: :rejected, rejection_reason: reason)
  end

  # Pays the open amount outside of a collection, so it is no longer settled on one
  # Booked in the accounts by the treasurer (geboekt), independent of the payment status.
  # Booking again replaces the number, e.g. to correct a typo.
  def book!(booking_number, booker)
    unless booking_number.is_a?(String) && booking_number.present?
      errors.add(:booking_number, 'moet ingevuld zijn')
      return false
    end

    update(booking_number: booking_number.strip, booked_at: Time.zone.now, booked_by: booker)
  end

  def booked?
    booked_at.present?
  end

  def mark_manually_paid!(payer)
    update(status: :paid, manually_paid_amount: manually_paid_amount + open_amount,
           manually_paid_by: payer, manually_paid_at: Time.zone.now, include_in_next_collection: false)
  end

  private

  def receipt_or_missing_receipt_reason
    if receipt.blank? && missing_receipt_reason.blank?
      errors.add(:receipt, 'of een reden waarom de bon ontbreekt is verplicht')
    elsif receipt.present? && missing_receipt_reason.present?
      errors.add(:missing_receipt_reason, 'mag niet ingevuld zijn als er een bon is')
    end
  end

  def amount_not_below_paid_amount
    return if amount.blank? || amount.abs >= paid_amount.abs

    errors.add(:amount, 'mag niet lager zijn dan het al uitbetaalde bedrag')
  end

  def locked_fields_unchanged
    return unless status_in_database.in?(LOCKED_STATUSES)
    return unless changed.intersect?(CONTENT_FIELDS)

    errors.add(:base, 'Deze declaratie is al afgehandeld en kan niet meer inhoudelijk worden aangepast')
  end

  # On approval (also when paid by Alpha, which is paid right away) and on content changes while approved
  def pdf_outdated?
    saved_change_to_approved_at? || (approved? && saved_changes.keys.intersect?(CONTENT_FIELDS))
  end

  def group_allows_declarations
    return if group.nil? || group.declarations_allowed?

    errors.add(:group, 'kan niet gekozen worden voor declaraties')
  end

  # Approving depends on it, so it can only change while the declaration is pending
  # The status is read under a row lock, like approving takes one, so an approval at the same time can not slip in
  def paid_by_alpha_unchanged_once_handled
    return unless paid_by_alpha_at_changed?
    return if self.class.lock.where(id:).pick(:status) == 'pending'

    errors.add(:paid_by_alpha, 'kan niet meer aangepast worden')
  end

  def enqueue_pdf_upload
    DeclarationPdfJob.perform_later(self)
  end
end
