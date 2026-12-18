require 'prawn'

# All text is converted to Windows-1252 in #printable, so the built-in fonts suffice
Prawn::Fonts::AFM.hide_m17n_warning = true

# Renders an approved declaration on A4: the details on top and the receipt (or the reason why it
# is missing) scaled into the remaining space. Further pages of a PDF receipt each get their own page.
class DeclarationPdf # rubocop:disable Metrics/ClassLength -- the whole layout of the PDF stays in one place
  DETAILS_MAX_HEIGHT = 220
  REASON_MAX_HEIGHT = 400

  # Without the IBAN for downloads by other members, e.g. GroupDeclarationsZip
  def initialize(declaration, include_iban: true)
    @declaration = declaration
    @include_iban = include_iban
  end

  # e.g. 2026-11-18_jan_de-vries_12_declaratie.pdf, based on the submission date so it never changes
  def filename
    first_name = user.first_name.parameterize
    last_name = [user.last_name_prefix, user.last_name].compact_blank.join(' ').parameterize
    "#{submitted_on.iso8601}_#{first_name}_#{last_name}_#{@declaration.id}_declaratie.pdf"
  end

  # The fiscal year of the purchase, e.g. 2026-2027.
  # A changed purchase date uploads the PDF again, and DeclarationPdfJob then removes the old file.
  def folder
    FiscalYear.folder(@declaration.purchase_date)
  end

  def render
    document = Prawn::Document.new(page_size: 'A4', margin: 40, info: { Title: "Declaratie #{@declaration.id}" })
    render_header(document)
    render_details(document)
    render_receipt(document)
    document.render
  end

  private

  def user
    @declaration.user
  end

  def submitted_on
    (@declaration.created_at || Time.zone.now).to_date
  end

  def render_header(document)
    document.text 'Declaratie C.S.V. Alpha', size: 20, style: :bold
    document.move_down 12
  end

  # The details are single line fields: squish them, so line breaks in e.g. the description
  # can not overflow the box and cut off the fields after it
  def render_details(document)
    fragments = details.flat_map do |label, value|
      [{ text: "#{label}: ", styles: [:bold] }, { text: "#{printable(value).squish}\n" }]
    end
    bounded_text(document, fragments, DETAILS_MAX_HEIGHT)
    document.move_down 12
  end

  # Text is rendered in a box of limited height that shrinks the font when needed,
  # so long or multiline input can never push the receipt onto a second page
  def bounded_text(document, fragments, max_height)
    box = Prawn::Text::Formatted::Box.new(fragments, document:, at: [0, document.cursor],
                                                     width: document.bounds.width, height: max_height,
                                                     overflow: :shrink_to_fit, min_font_size: 5)
    box.render
    document.move_down box.height
  end

  def details
    fields = {
      'Declaratienummer' => @declaration.id,
      'Naam' => user.full_name,
      'IBAN' => iban,
      'Bedrag' => ActiveSupport::NumberHelper.number_to_currency(@declaration.amount, unit: '€', separator: ',',
                                                                                      delimiter: '.'),
      'Omschrijving' => @declaration.description
    }
    fields.delete('IBAN') unless @include_iban
    fields.merge(optional_details, dates)
  end

  # Only shown when filled in
  def optional_details
    { 'Commissie' => @declaration.group&.name,
      'Betaald door' => ('Alpha (niets terug te betalen)' if @declaration.paid_by_alpha?),
      'Opmerkingen' => @declaration.remarks }.compact_blank
  end

  def dates
    {
      'Aankoopdatum' => format_date(@declaration.purchase_date),
      'Ingediend op' => format_date(@declaration.created_at),
      'Goedgekeurd door' => @declaration.approved_by&.full_name,
      'Goedgekeurd op' => format_date(@declaration.approved_at)
    }
  end

  def iban
    mandate = user.mandates.active.last
    mandate ? "#{mandate.iban} t.n.v. #{mandate.iban_holder}" : 'geen actief mandaat'
  end

  def format_date(date)
    date&.strftime('%d-%m-%Y')
  end

  def render_receipt(document)
    document.stroke_horizontal_rule
    document.move_down 12

    if @declaration.receipt.present?
      render_receipt_image(document)
    else
      document.text 'Bon ontbreekt', size: 14, style: :bold
      document.move_down 6
      # The reason is limited to 1000 characters (see Declaration), squished that always fits the box
      bounded_text(document, [{ text: "Reden: #{printable(@declaration.missing_receipt_reason).squish}" }],
                   [document.cursor, REASON_MAX_HEIGHT].min)
    end
  end

  # A PDF receipt that ghostscript can not read (e.g. damaged or encrypted) should not block
  # the download or the Nextcloud upload; the original file stays available in Amber
  def render_receipt_image(document)
    receipt_images do |paths|
      paths.each_with_index do |path, index|
        document.start_new_page if index.positive?
        document.image path, fit: [document.bounds.width, document.cursor], position: :center
      end
    end
  rescue PdfRasterizer::Error
    document.text 'Bon kon niet worden weergegeven, zie het originele bestand in Amber', size: 14, style: :bold
  end

  # The built-in PDF fonts only support Windows-1252, replace anything else (e.g. emoji)
  def printable(value)
    value.to_s.encode('Windows-1252', invalid: :replace, undef: :replace, replace: '?').encode('UTF-8')
  end

  # Prawn can only embed JPG and PNG, receipts are stored as JPG or PDF.
  # The pages of a PDF receipt are rasterized, see PdfRasterizer.
  def receipt_images(&)
    return yield([@declaration.receipt.path]) unless @declaration.receipt.pdf?

    PdfRasterizer.pages(@declaration.receipt.path) { |paths| yield paths.sort }
  end
end
