require 'rails_helper'

RSpec.describe FiscalYear do
  describe '.of' do
    it { expect(described_class.of(Date.new(2026, 7, 31))).to eq 2025 }
    it { expect(described_class.of(Date.new(2026, 8, 1))).to eq 2026 }
  end

  describe '.dates' do
    it { expect(described_class.dates(2025)).to eq Date.new(2025, 8, 1)..Date.new(2026, 7, 31) }
  end

  describe '.folder' do
    it { expect(described_class.folder(Date.new(2026, 12, 20))).to eq '2026-2027' }
    it { expect(described_class.folder(Date.new(2027, 3, 1))).to eq '2026-2027' }
  end
end
