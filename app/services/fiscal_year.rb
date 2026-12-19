# Alpha's fiscal year (boekjaar) runs from 1 August to 31 July, e.g. 2026 is 2026/2027
module FiscalYear
  START_MONTH = 8
  # A committee closes its previous year after it ended, so it can download a year up to 10 months after
  RECENT_MONTHS = 10

  def self.of(date)
    date.month >= START_MONTH ? date.year : date.year - 1
  end

  # The fiscal years that ran at some point in the last RECENT_MONTHS months
  def self.recent(date = Time.zone.today)
    of(date - RECENT_MONTHS.months)..of(date)
  end

  # As a folder name on Nextcloud, e.g. 2026-2027 (a slash would make a subfolder)
  def self.folder(date)
    year = of(date)
    "#{year}-#{year + 1}"
  end
end
