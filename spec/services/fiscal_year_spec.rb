require 'rails_helper'

RSpec.describe FiscalYear do
  describe '.of' do
    it { expect(described_class.of(Date.new(2026, 7, 31))).to eq 2025 }
    it { expect(described_class.of(Date.new(2026, 8, 1))).to eq 2026 }
  end

  describe '.recent' do
    it { expect(described_class.recent(Date.new(2026, 12, 19))).to eq 2025..2026 }
    it { expect(described_class.recent(Date.new(2027, 5, 31))).to eq 2025..2026 }
    it { expect(described_class.recent(Date.new(2027, 6, 1))).to eq 2026..2026 }
  end

  describe '.folder' do
    it { expect(described_class.folder(Date.new(2026, 12, 20))).to eq '2026-2027' }
    it { expect(described_class.folder(Date.new(2027, 3, 1))).to eq '2026-2027' }
  end
end
