# frozen_string_literal: true

class V1::StoredMailResource < V1::ApplicationResource
  self.model = StoredMail

  with_timestamps

  attribute :received_at, :datetime, writable: false
  attribute :sender, :string, writable: false
  attribute :subject, :string, writable: false
  attribute :plain_body, :string, writable: false do
    mail(@object).text_part.body.decoded.force_encoding('ISO-8859-1').encode('UTF-8')
  end
  attribute :attachments, :array, writable: false do
    # :nocov:
    mail(@object).attachments.map do |attachment|
      file = StringIO.new(attachment.to_s)
      { name: attachment.filename, size: file.size }
    end
    # :nocov:
  end

  belongs_to :mail_alias

  def base_scope
    scope = super
    scope = scope.includes(inbound_email: { raw_email_attachment: :blob }) if index_action?
    scope
  end

  private

  # Attribute blocks run in the serializer, so the stored mail is passed in
  def mail(stored_mail)
    stored_mail.inbound_email.mail
  end
end
