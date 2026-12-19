# Alpha's fiscal year (boekjaar) runs from 1 August to 31 July, e.g. 2026 is 2026/2027
module FiscalYear
  START_MONTH = 8

  def self.of(date)
    date.month >= START_MONTH ? date.year : date.year - 1
  end

  # e.g. 2025 is 1 August 2025 up to and including 31 July 2026
  def self.dates(year)
    Date.new(year, START_MONTH)..(Date.new(year + 1, START_MONTH) - 1)
  end

  # As a folder name on Nextcloud, e.g. 2026-2027 (a slash would make a subfolder)
  def self.folder(date)
    year = of(date)
    "#{year}-#{year + 1}"
  end
end
