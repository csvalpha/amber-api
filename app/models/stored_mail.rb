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
  # the HTML (the mail is still readable, instead of the whole moderation list failing).
  def plain_body
    mail = inbound_email.mail
    part = mail.text_part || mail.html_part || mail
    part.body.decoded.force_encoding('ISO-8859-1').encode('UTF-8')
  end
end
