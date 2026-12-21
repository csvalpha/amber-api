# Free text in a CSV (names come from imports, descriptions from members) that starts with = + - or @
# would run as a formula in a spreadsheet, the apostrophe makes it plain text
module SpreadsheetText
  def self.safe(text)
    text.to_s.match?(/\A[=+\-@\t\r]/) ? "'#{text}" : text
  end
end
