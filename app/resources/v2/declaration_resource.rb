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
  attribute :status, :string, writable: false, filterable: true
  attribute :rejection_reason, :string, writable: false
  attribute :include_in_next_collection, :boolean, writable: :treasurer_update?, filterable: true
  attribute :approved_at, :datetime, writable: false
  attribute :paid_amount, :big_decimal, only: [:readable]
  attribute :open_amount, :big_decimal, only: [:readable]
  attribute :pdf_uploaded_at, :datetime, writable: false
  # The UI can not read Content-Disposition (not exposed via CORS), so it gets the name here
  attribute :pdf_filename, :string, only: [:readable] do
    DeclarationPdf.new(@object).filename if @object.approved_at.present?
  end
  attribute :manually_paid_amount, :big_decimal, writable: false
  attribute :manually_paid_at, :datetime, writable: false
  attribute :user_id, :integer, only: [:filterable]

  belongs_to :user
  belongs_to :approved_by, resource: V2::UserResource
  belongs_to :manually_paid_by, resource: V2::UserResource
  has_many :transactions, resource: V2::Debit::TransactionResource

  searchable :description

  sets_author :user

  after_destroy do |declaration|
    unless declaration.user_id == current_user.id
      DeclarationMailer.deleted_email(declaration.user, declaration.description, declaration.amount,
                                      current_user).deliver_later
    end
  end

  # Only the treasurer decides whether an existing declaration goes into the next collection
  def treasurer_update?(declaration)
    declaration.persisted? && current_user&.permission?(:update, Declaration)
  end
end
