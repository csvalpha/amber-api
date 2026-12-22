class V2::StoredMailResource < V2::ApplicationResource
  attribute :received_at, :datetime, only: %i[readable sortable]
  attribute :sender, :string, only: [:readable]
  attribute :subject, :string, only: [:readable]
  attribute :plain_body, :string, only: [:readable]
  attribute :attachments, :array, only: [:readable] do
    # simplecov:disable (the stored mail factory has no attachments, like in v1)
    @object.inbound_email.mail.attachments.map do |attachment|
      { name: attachment.filename, size: attachment.to_s.bytesize }
    end
    # simplecov:enable
  end
  attribute :mail_alias_id, :integer, only: [:filterable]

  belongs_to :mail_alias

  # The received_at column is not filled for new mails (received_at reads the date of the mail),
  # the mail is stored when it comes in
  sort :received_at do |scope, direction|
    scope.order(created_at: direction)
  end

  # Every rendered mail is parsed from its raw email
  def base_scope
    return super unless %i[index show].include?(current_action)

    super.includes(inbound_email: { raw_email_attachment: :blob })
  end
end
