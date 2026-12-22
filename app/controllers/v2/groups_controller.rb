class V2::GroupsController < V2::ApplicationController
  include GroupActions

  # Declaring set_model again replaces the callback of GroupActions, so it lists its actions too
  before_action :set_model, only: %i[export declarations]

  # CSV of the active members, with the requested user attributes the current user may read
  def export
    authorize @model
    description = params[:description]

    return head :unprocessable_entity if description.blank?

    send_export_notification(description)
    send_data User.active_users_for_group(@model).to_csv(exported_user_attributes),
              filename: "users-#{Time.zone.today}.csv"
  end

  private

  def send_export_notification(description)
    return unless Rails.env.production? || Rails.env.staging?

    # simplecov:disable
    UserExportMailerJob.perform_later(current_user, @model, exported_user_attributes.join(', '), description)
    # simplecov:enable
  end

  def exported_user_attributes
    @exported_user_attributes ||= begin
      requested = (params[:user_attrs].presence || 'id').split(',').map(&:to_sym)
      readable_user_attributes & requested
    end
  end

  # Like v1: what the current user may read of a user who shares nothing with them
  def readable_user_attributes
    resource = V2::UserResource.new
    user = User.new
    readable = V2::UserResource.attributes.select do |_name, attribute|
      guard = attribute[:readable]
      guard == true || (guard.is_a?(Symbol) && readable_guard?(resource, guard, user))
    end
    readable.keys
  end

  # A guard gets the record when it takes one argument, like Graphiti calls it
  def readable_guard?(resource, guard, user)
    resource.method(guard).arity.zero? ? resource.public_send(guard) : resource.public_send(guard, user)
  end
end
