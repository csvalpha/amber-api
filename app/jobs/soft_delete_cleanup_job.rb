class SoftDeleteCleanupJob < ApplicationJob
  queue_as :default

  def perform
    models.each do |model|
      next unless model.respond_to?(:only_deleted)
      next unless model.table_name

      records = model.only_deleted.where(deleted_at: ...2.years.ago)
      records.each { |record| really_destroy(record) }
    end
    HealthCheckJob.perform_now(:soft_delete_cleanup)
  end

  private

  # A single record that is still referenced by another record should not prevent all other records from being removed
  def really_destroy(record)
    record.really_destroy!
  rescue ActiveRecord::InvalidForeignKey => e
    Sentry.capture_exception(e, extra: { model: record.class.name, id: record.id })
  rescue ActiveRecord::StaleObjectError, ActiveRecord::RecordNotFound
    # An earlier destroy in this run (for example of a form with its responses) already changed or
    # removed this record, so there is nothing left to clean up
    nil
  end

  def models
    ActiveRecord::Base.descendants
  end
end
