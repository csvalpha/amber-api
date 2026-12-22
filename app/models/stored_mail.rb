class StoredMail < ApplicationRecord
  belongs_to :mail_alias
  belongs_to :inbound_email, class_name: 'ActionMailbox::InboundEmail'

  scope :stored_mails_moderated_by_user, lambda { |user|
    joins(:mail_alias).merge(MailAlias.mail_aliases_moderated_by_user(user))
  }

  # Define some getters
  def received_at
    inbound_email.mail.date
  end

  def sender
    inbound_email.mail.from.first
  end

  def subject
    inbound_email.mail.subject
  end

  # The text part of the mail. A mail of one part is that part, a mail with only an HTML part shows
  # the HTML (the mail is still readable, instead of the whole moderation list failing), a mail of
  # only attachments has no text. Decoded with the charset of the part.
  def plain_body
    mail = inbound_email.mail
    part = mail.multipart? ? mail.text_part || mail.html_part : mail
    return '' unless part

    text = part.decoded
    text = text.dup.force_encoding(Encoding::UTF_8) unless text.encoding == Encoding::UTF_8
    text.scrub
  end
end
