class V2::UsersController < V2::ApplicationController
  before_action :doorkeeper_authorize!, except: %i[activate_account reset_password]

  include UserActions

  before_action :verify_password_change, only: :update

  private

  # A new password needs the old one; a blank password means no change
  def verify_password_change
    attributes = params.dig(:data, :attributes)
    return unless attributes.is_a?(ActionController::Parameters)

    old_password = attributes.delete(:old_password)
    return attributes.delete(:password) if attributes[:password].blank?

    user = User.find(params[:id])
    render json: old_password_invalid_error, status: :unprocessable_entity unless user.authenticate(old_password)
  end
end
