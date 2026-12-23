# Moderation actions of stored mails, shared by the v1 and v2 API.
# The including controller defines set_model and limit_error.
module StoredMailActions
  extend ActiveSupport::Concern

  included do
    before_action :set_model, only: %i[accept reject]
    before_action :check_improvmx_limit, only: %i[accept]
  end

  def accept
    authorize @model

    MailForwardJob.perform_later(@model)
    MailModerationMailer.accept_email(@model.sender, @model, current_user).deliver_later

    @model.destroy

    Rails.cache.write('improvmx_send', 1, expires_in: ttl_to_midnight)
  end

  def reject
    authorize @model

    MailModerationMailer.reject_email(@model.sender, @model, current_user).deliver_later

    @model.destroy
  end

  private

  def check_improvmx_limit
    limit_error if Rails.cache.exist?('improvmx_send')
  end

  def ttl_to_midnight
    24.hours.seconds - Time.zone.now.seconds_since_midnight
  end
end
