require 'csv'
require 'zip'

# The declarations of a committee in one fiscal year, for the final calculation by its own treasurer:
# the declaration PDFs numbered on purchase date, plus an overview with the total.
# The PDFs leave out the IBAN, members of the committee may not see each other's bank account.
class GroupDeclarationsZip
  STATUSES = %w[approved partially_paid paid].freeze
  OVERVIEW_HEADERS = %w[Nr Bestand Datum Voornaam Achternaam Omschrijving Bedrag Status].freeze

  def initialize(group, fiscal_year)
    @group = group
    @fiscal_year = fiscal_year
  end

  # e.g. 2025-2026_barcie_declaraties.zip
  def filename
    "#{FiscalYear.folder(Date.new(@fiscal_year, 8, 1))}_#{@group.name.parameterize}_declaraties.zip"
  end

  def declarations
    @declarations ||= Declaration.where(group: @group, status: STATUSES).in_fiscal_year(@fiscal_year)
                                 .includes(:user, :approved_by).order(:purchase_date, :id).to_a
  end

  def render
    buffer = Zip::OutputStream.write_buffer do |zip|
      declarations.each_with_index do |declaration, index|
        zip.put_next_entry(entry_name(declaration, index))
        zip.write DeclarationPdf.new(declaration, include_iban: false).render
      end
      zip.put_next_entry('overzicht.csv')
      zip.write overview
    end
    buffer.string
  end

  # e.g. 001_2026-03-14_jan_12,50.pdf
  def entry_name(declaration, index)
    number = (index + 1).to_s.rjust(3, '0')
    "#{number}_#{declaration.purchase_date.iso8601}_#{declaration.user.first_name.parameterize}_" \
      "#{format_amount(declaration.amount)}.pdf"
  end

  private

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
