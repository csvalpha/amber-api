require 'csv'

# CSV of what is still open per member after a collection: approved declarations Alpha still has to pay
# back, and what was above the cap and goes to the next collection. Uploaded by OutstandingCreditsExportJob.
class OutstandingCreditsExport
  HEADERS = ['Naam', 'Gebruikersnaam', 'Tegoed declaraties', 'Openstaand bedrag incasso'].freeze

  def initialize(collection)
    @collection = collection
  end

  # e.g. 2026-12-20_incasso-december_12_openstaande_tegoeden.csv
  def filename
    "#{@collection.date.to_date.iso8601}_#{@collection.name.parameterize}_#{@collection.id}_openstaande_tegoeden.csv"
  end

  # The fiscal year of the collection date, e.g. 2026-2027
  def folder
    FiscalYear.folder(@collection.date.to_date)
  end

  def to_csv
    CSV.generate do |csv|
      csv << HEADERS
      rows.each { |row| csv << row }
    end
  end

  private

  def rows
    users.filter_map do |user|
      credit = declaration_credits[user.id]
      outstanding = user.outstanding_amount
      next if credit.zero? && outstanding.zero?

      [spreadsheet_safe(user.full_name), user.username, format('%.2f', credit), format('%.2f', outstanding)]
    end
  end

  # Names come from imports without restrictions; a leading = + - or @ would run as a formula in Excel
  def spreadsheet_safe(text)
    text.match?(/\A[=+\-@\t\r]/) ? "'#{text}" : text
  end

  def users
    owing = Debit::Transaction.carry_over_outstanding.select(:user_id)
    User.where(id: declaration_credits.keys).or(User.where(id: owing)).order(:first_name, :last_name)
  end

  # Open amount per user id of the approved and partially paid declarations
  def declaration_credits
    @declaration_credits ||= Declaration.where(status: %w[approved partially_paid])
                                        .each_with_object(Hash.new(0)) do |declaration, credits|
      credits[declaration.user_id] += declaration.open_amount
    end
  end
end
