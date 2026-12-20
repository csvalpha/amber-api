require 'csv'
require 'zip'

# The declarations of a committee in a period, for the final calculation by its own treasurer:
# the declaration PDFs numbered on purchase date, plus an overview with the total.
# The treasurer of Alpha picks a fiscal year, committee members get the last RECENT_MONTHS months.
# The PDFs have no IBAN on them, members of the committee may not see each other's bank account.
class GroupDeclarationsZip
  STATUSES = %w[approved partially_paid paid].freeze
  OVERVIEW_HEADERS = %w[Nr Bestand Datum Voornaam Achternaam Omschrijving Bedrag Status].freeze

  RECENT_MONTHS = 10

  # e.g. 2025-2026_barcie_declaraties.zip
  def self.fiscal_year(group, year)
    new(group, FiscalYear.dates(year), FiscalYear.folder(Date.new(year, FiscalYear::START_MONTH)))
  end

  # e.g. laatste-10-maanden_2026-12-19_barcie_declaraties.zip
  def self.recent(group, today = Time.zone.today)
    new(group, (today - RECENT_MONTHS.months)..today, "laatste-#{RECENT_MONTHS}-maanden_#{today.iso8601}")
  end

  def initialize(group, dates, label)
    @group = group
    @dates = dates
    @label = label
  end

  def filename
    "#{@label}_#{@group.name.parameterize}_declaraties.zip"
  end

  def declarations
    @declarations ||= Declaration.where(group: @group, status: STATUSES, purchase_date: @dates)
                                 .includes(:user, :approved_by).order(:purchase_date, :id).to_a
  end

  def render
    buffer = Zip::OutputStream.write_buffer do |zip|
      declarations.each_with_index do |declaration, index|
        zip.put_next_entry(entry_name(declaration, index))
        zip.write pdf_for(declaration)
      end
      zip.put_next_entry('overzicht.csv')
      zip.write overview
    end
    buffer.string
  end

  # e.g. 001_2026-03-14_jan_taart-voor-de-borrel_12,50.pdf (the description shortened, it can be 255 characters)
  def entry_name(declaration, index)
    number = (index + 1).to_s.rjust(3, '0')
    description = declaration.description.parameterize.truncate(40, omission: '').delete_suffix('-')
    "#{number}_#{declaration.purchase_date.iso8601}_#{declaration.user.first_name.parameterize}_" \
      "#{description}_#{format_amount(declaration.amount)}.pdf"
  end

  private

  # Rendering is slow for PDF receipts (ghostscript), so the PDF DeclarationPdfJob stored is used when there is one
  def pdf_for(declaration)
    stored_pdf(declaration) || DeclarationPdf.new(declaration).render
  end

  # Only a file at the current path: uploads from before the fiscal year folders still have the IBAN on them,
  # and a changed purchase date moves the PDF (until the job has run it is rendered here instead)
  def stored_pdf(declaration)
    path = declaration.pdf_path
    return unless NextcloudWebdav.configured? && path.present? && path == DeclarationPdf.new(declaration).nextcloud_path

    nextcloud.download(path).presence
  rescue NextcloudWebdav::Error, HTTP::Error
    nil
  end

  def nextcloud
    @nextcloud ||= NextcloudWebdav.from_config
  end

  def overview
    CSV.generate do |csv|
      csv << OVERVIEW_HEADERS
      declarations.each_with_index { |declaration, index| csv << overview_row(declaration, index) }
      csv << ['Totaal', nil, nil, nil, nil, nil, format_amount(declarations.sum(&:amount)), nil]
    end
  end

  def overview_row(declaration, index)
    user = declaration.user
    texts = [user.first_name, [user.last_name_prefix, user.last_name].compact_blank.join(' '), declaration.description]
    [index + 1, entry_name(declaration, index), declaration.purchase_date.iso8601,
     *texts.map { |text| SpreadsheetText.safe(text) }, format_amount(declaration.amount), declaration.status]
  end

  def format_amount(amount)
    format('%.2f', amount).tr('.', ',')
  end
end
