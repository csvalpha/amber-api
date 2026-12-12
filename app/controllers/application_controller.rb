class ApplicationController < JSONAPI::ResourceController
  include ApiAuthentication

  protect_from_forgery with: :null_session
  rescue_from Pundit::NotAuthorizedError, with: :user_not_authorized

  # Disable content_type check, since it makes testing practically impossible
  # and does not add any layers of usefulness or security.
  # TODO: Remove when JR docs include instructions on rspec with this header
  def verify_content_type_header
    true
  end

  private

  def user_not_authorized
    head :forbidden
  end
end
