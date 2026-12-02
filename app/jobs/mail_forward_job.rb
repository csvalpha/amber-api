require 'http'
# simplecov:disable
class MailForwardJob < ApplicationJob
  queue_as :mail_handlers

  def perform(stored_mail)
    mail_alias = stored_mail.mail_alias
    mail_alias.recipients.each do |recipient|
      # Don't send the mail to the sender
      next if stored_mail.inbound_email.mail.from.include? recipient.email

      MailForwardSendJob.perform_later(stored_mail, recipient.email_for_mail_alias(mail_alias))
    end
  end
end
# simplecov:enable
