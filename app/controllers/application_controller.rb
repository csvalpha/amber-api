# Base of the endpoints outside the versioned API (see V2::ApplicationController for the API itself)
class ApplicationController < ActionController::API
  include ApiAuthentication
end
