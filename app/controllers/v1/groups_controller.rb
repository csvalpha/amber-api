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

  # e.g. ?fiscal_year=2025 for 1 August 2025 up to and including 31 July 2026
  def declarations
    authorize @model
    fiscal_year = Integer(params[:fiscal_year], exception: false)
    return head :unprocessable_entity unless fiscal_year
    # Committee members only get recent years, the treasurer any year
    return head :forbidden unless current_user.permission?(:read, Declaration) || FiscalYear.recent.cover?(fiscal_year)

    zip = GroupDeclarationsZip.new(@model, fiscal_year)
    send_data zip.render, filename: zip.filename, type: 'application/zip'
  end

  private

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
