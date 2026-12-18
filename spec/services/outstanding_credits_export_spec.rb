require 'rails_helper'

RSpec.describe OutstandingCreditsExport do
  subject(:export) { described_class.new(collection) }

  let(:collection) { create(:collection, name: 'Incasso december', date: Date.new(2026, 12, 20)) }
  let(:rows) { CSV.parse(export.to_csv) }

  describe '#filename' do
    it { expect(export.filename).to eq "2026-12-20_incasso-december_#{collection.id}_openstaande_tegoeden.csv" }
  end

  describe '#folder' do
    it { expect(export.folder).to eq '2026-2027' }
  end

  describe '#to_csv' do
    let(:creditor) { create(:user, first_name: 'Anna') }
    let(:debtor) { create(:user, first_name: 'Bram') }

    before do
      create(:declaration, :approved, user: creditor, amount: 12.5)
      create(:declaration, user: create(:user), amount: 99) # pending, not open yet
      previous = create(:collection)
      create(:transaction, collection: previous, user: debtor, amount: 250)
      create(:transaction, collection: previous, user: debtor, amount: -50, carried_over: true)
      previous.update!(finalized_at: Time.zone.now)
      create(:user) # nothing open
    end

    it { expect(rows.first).to eq described_class::HEADERS }

    it do
      expect(rows.drop(1)).to eq [[creditor.full_name, creditor.username, '12.50', '0.00'],
                                  [debtor.full_name, debtor.username, '0.00', '50.00']]
    end

    it 'does not let a name run as a formula' do
      creditor.update!(first_name: '=1+1')
      expect(rows.second.first).to start_with "'=1+1"
    end
  end
end
