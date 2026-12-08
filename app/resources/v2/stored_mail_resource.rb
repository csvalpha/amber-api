class V2::StoredMailResource < V2::ApplicationResource
  attribute :received_at, :datetime, only: [:readable]
  attribute :sender, :string, only: [:readable]
  attribute :subject, :string, only: [:readable]
  attribute :plain_body, :string, only: [:readable] do
    @object.inbound_email.mail.text_part.body.decoded.force_encoding('ISO-8859-1').encode('UTF-8')
  end
  attribute :attachments, :array, only: [:readable] do
    # simplecov:disable (the stored mail factory has no attachments, like in v1)
    @object.inbound_email.mail.attachments.map do |attachment|
      { name: attachment.filename, size: attachment.to_s.bytesize }
    end
    # simplecov:enable
  end
  attribute :mail_alias_id, :integer, only: [:filterable]

  belongs_to :mail_alias

  # Every rendered mail is parsed from its raw email
  def base_scope
    return super unless %i[index show].include?(current_action)

    super.includes(inbound_email: { raw_email_attachment: :blob })
  end
end
