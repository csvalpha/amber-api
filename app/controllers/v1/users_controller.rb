class V1::UsersController < V1::ApplicationController
  before_action :doorkeeper_authorize!, except: %i[activate_account reset_password get_related_resource]

  include UserActions

  before_action :set_model, only: %i[update archive activate_account resend_activation_mail
                                     generate_otp_secret activate_otp]

  def update
    password = params.dig('data', 'attributes', 'password')
    old_password = params.dig('data', 'attributes', 'old_password')
    if password.present? && !@model.authenticate(old_password)
      render json: old_password_invalid_error, status: :unprocessable_entity
    else
      remove_password_from_params_when_blank?
      super
    end
  end

  def context
    super.merge(model: @model)
  end

  private

  def remove_password_from_params_when_blank?
    params[:data][:attributes].delete(:password) if params[:data][:attributes][:password].blank?
  end
end
