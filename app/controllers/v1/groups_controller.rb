class V1::GroupsController < V1::ApplicationController
  before_action :doorkeeper_authorize!, except: %i[get_related_resource]
  before_action :set_model, only: %i[export declarations]

  def export
    authorize @model
    description = params[:description]

    return head :unprocessable_entity if description.blank?

    send_export_notifications(description)
    records = User.active_users_for_group(@model)
    send_data records.to_csv(permitted_serializable_user_attributes),
              filename: "users-#{Time.zone.today}.csv"
  end

  # The treasurer picks a fiscal year, e.g. ?fiscal_year=2025 for 1 August 2025 up to and including
  # 31 July 2026. Committee members always get the last months (GroupDeclarationsZip::RECENT_MONTHS).
  def declarations
    authorize @model
    zip = declarations_zip
    return head :unprocessable_entity unless zip

    send_data zip.render, filename: zip.filename, type: 'application/zip'
  end

  private

  def declarations_zip
    return GroupDeclarationsZip.recent(@model) unless current_user.permission?(:read, Declaration)

    fiscal_year = Integer(params[:fiscal_year], exception: false)
    GroupDeclarationsZip.fiscal_year(@model, fiscal_year) if fiscal_year
  end

  def send_export_notifications(description)
    return unless Rails.env.production? || Rails.env.staging?

    # simplecov:disable
    UserExportMailerJob.perform_later(
      current_user, @model, permitted_serializable_user_attributes.join(', '), description
    )
    # simplecov:enable
  end

  def permitted_serializable_user_attributes
    @permitted_serializable_user_attributes ||= begin
      attributes = V1::UserResource.new(User.new, context).fetchable_fields
      attrs = params[:user_attrs].presence || 'id'
      attributes & attrs.split(',').map(&:to_sym)
    end
  end
end
