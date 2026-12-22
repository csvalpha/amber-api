# Who may open the Sidekiq dashboard (/sidekiq): a user with sidekiq_access, logged in to amber-ui
# with a valid (not revoked or expired) access token in the session cookie.
class AuthConstraint
  def self.sidekiq?(request)
    token = session_token(request)
    return false if token.blank?

    # A key of our own (never the raw token, which could match another cache entry), holding only true or false
    Rails.cache.fetch("sidekiq_access/#{Digest::SHA256.hexdigest(token)}", expires_in: 1.minute) do
      access_token = Doorkeeper::AccessToken.by_token(token)
      access_token&.accessible? == true &&
        User.sidekiq_access.login_enabled.exists?(access_token.resource_owner_id)
    end
  end

  def self.session_token(request)
    session = request.cookie_jar['ember_simple_auth-session']
    return if session.blank?

    token = JSON.parse(session).dig('authenticated', 'access_token')
    token if token.is_a?(String)
  rescue JSON::ParserError
    nil
  end
end
