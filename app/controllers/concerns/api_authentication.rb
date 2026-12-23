# Authentication and error reporting, shared by V2::ApplicationController and the endpoints outside the versioned API
module ApiAuthentication
  extend ActiveSupport::Concern
  # Included as a dependency, so the public pundit_user below wins over Pundit's protected one
  # (V2 resources call it on the controller, their Graphiti context)
  include Pundit::Authorization

  included do
    before_action :set_paper_trail_whodunnit
    before_action :set_sentry_context
  end

  def pundit_user
    current_user || current_application
  end

  def current_user
    # rubocop:disable-next Rails/FindByOrAssignmentMemoization
    @current_user ||= User.find_by(id: doorkeeper_token&.resource_owner_id)
  end

  def current_application
    doorkeeper_token&.application
  end

  private

  def set_sentry_context
    Sentry.set_user(
      id: current_user.try(:id)
    )
    Sentry.set_extras(
      params: params.to_unsafe_h,
      url: request.url
    )
  end
end
