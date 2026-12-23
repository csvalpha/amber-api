# Member actions of groups, shared by the v1 and v2 API.
# The including controller defines set_model.
module GroupActions
  extend ActiveSupport::Concern

  included do
    before_action :set_model, only: %i[declarations]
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
end
