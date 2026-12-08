# Member actions of debit collections, shared by the v1 and v2 API.
# The including controller defines set_model and render_model_errors(model).
module CollectionActions
  extend ActiveSupport::Concern

  included do
    before_action :set_model, only: %i[sepa finalize]
  end

  # Settles the pending declaration credits on this collection and locks it,
  # so the downloaded SEPA file always matches the transactions in Amber
  def finalize
    authorize @model
    return render_model_errors(@model) unless @model.finalize!

    head :no_content
  end

  def sepa
    authorize Debit::Collection
    return head :not_found unless @model.transactions.any?

    unless @model.finalized?
      @model.errors.add(:finalized_at, 'incasso moet eerst definitief gemaakt worden')
      return render_model_errors(@model)
    end

    sepa_files = @model.to_sepa
    return render_model_errors(@model) if sepa_files.blank?

    send_compressed_sepa_files(sepa_files)
  end

  private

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
end
