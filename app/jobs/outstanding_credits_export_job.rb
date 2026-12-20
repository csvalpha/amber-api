# Uploads the outstanding credits after a collection to Nextcloud, like DeclarationPdfJob does for declarations.
# The same collection always gets the same path, so a later download overwrites the earlier export.
class OutstandingCreditsExportJob < ApplicationJob
  queue_as :default

  retry_on NextcloudWebdav::Error, HTTP::Error, wait: :polynomially_longer, attempts: 5
  discard_on ActiveJob::DeserializationError

  def perform(collection)
    unless NextcloudWebdav.configured?
      return Rails.logger.warn('Nextcloud not configured, skipping outstanding credits export')
    end

    export = OutstandingCreditsExport.new(collection)
    path = File.join(Rails.application.config.x.nextcloud_outstanding_credits_path, export.folder, export.filename)
    NextcloudWebdav.from_config.upload(path, export.to_csv)
  end
end
