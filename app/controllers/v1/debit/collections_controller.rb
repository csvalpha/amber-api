module V1::Debit
  class CollectionsController < V1::ApplicationController
    before_action :set_model, only: %i[sepa finalize suggested_cap]

    # Settles the pending declaration credits on this collection and locks it,
    # so the downloaded SEPA file always matches the transactions in Amber
    def finalize
      authorize @model
      return render json: error_response, status: :unprocessable_entity unless @model.finalize!

      head :no_content
    end

    # The highest cap whose SEPA files fit in params[:files] files, with the totals for that cap
    def suggested_cap
      authorize @model
      files = Integer(params[:files], exception: false)
      cap = @model.suggested_cap(files) if files&.positive? && !@model.finalized?
      return render json: { cap: }.merge(@model.cap_summary(cap)) if cap

      @model.errors.add(:files, suggested_cap_error(files))
      render json: error_response, status: :unprocessable_entity
    end

    def sepa
      authorize Debit::Collection
      return head :not_found unless @model.transactions.any?

      unless @model.finalized?
        @model.errors.add(:finalized_at, 'incasso moet eerst definitief gemaakt worden')
        return render json: error_response, status: :unprocessable_entity
      end

      sepa_files = @model.to_sepa
      return render json: error_response, status: :unprocessable_entity if sepa_files.blank?

      schedule_outstanding_credits_export
      send_compressed_sepa_files(sepa_files)
    end

    private

    def set_model
      @model = model_class.find(params[:id])
    rescue ActiveRecord::RecordNotFound
      head :not_found
    end

    def suggested_cap_error(files)
      return 'incasso is al definitief gemaakt' if @model.finalized?
      return 'moet een positief getal zijn' unless files&.positive?

      "past met geen enkel plafond in #{files} bestanden"
    end

    # A while after the download, so the export is made once the treasurer is done with the collection
    # The treasurer still gets the SEPA files when the job can not be queued (e.g. Redis is down)
    def schedule_outstanding_credits_export
      OutstandingCreditsExportJob.set(wait: 5.minutes).perform_later(@model)
    rescue StandardError => e
      Sentry.capture_exception(e, extra: { collection_id: @model.id })
    end

    def send_compressed_sepa_files(sepa_files)
      date_string = Time.zone.today.strftime('%Y-%m-%d')

      compressed_filestream = Zip::OutputStream.write_buffer do |zip|
        sepa_files.each_with_index do |sepa, index|
          zip.put_next_entry("sepa_#{date_string}_deel_#{index + 1}.xml")
          zip.write sepa.to_xml('pain.008.001.02')
        end
      end

      send_data compressed_filestream.string, type: 'application/zip'
    end

    def error_response
      resource = V1::Debit::CollectionResource.new(@model, {})
      errors = JSONAPI::Exceptions::ValidationErrors.new(resource).errors
      JSONAPI::ErrorsOperationResult.new(422, errors)
    end
  end
end
