require 'rails_helper'

RSpec.describe SpreadsheetText do
  describe '.safe' do
    it { expect(described_class.safe('=1+1')).to eq "'=1+1" }
    it { expect(described_class.safe('+31')).to eq "'+31" }
    it { expect(described_class.safe('-5')).to eq "'-5" }
    it { expect(described_class.safe('@SUM(A1)')).to eq "'@SUM(A1)" }
    it { expect(described_class.safe('Jan de Vries')).to eq 'Jan de Vries' }
    it { expect(described_class.safe(nil)).to be_nil }
  end
end
