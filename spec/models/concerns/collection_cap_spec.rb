require 'rails_helper'

RSpec.describe CollectionCap do
  let(:collection) { create(:collection) }

  def owes(amount, user: create(:user))
    create(:transaction, collection:, user:, amount:)
    user
  end

  describe '.split_by_limit' do
    it { expect(Debit::Collection.split_by_limit([3, 4, 5, 2], 7, &:itself)).to eq [[3, 4], [5, 2]] }
    it { expect(Debit::Collection.split_by_limit([3, 4], 7, &:itself)).to eq [[3, 4]] }
    it { expect(Debit::Collection.split_by_limit([8, 1], 7, &:itself)).to eq [[8], [1]] }
    it { expect(Debit::Collection.split_by_limit([], 7, &:itself)).to eq [] }
  end

  describe 'max_user_amount' do
    it { expect(build(:collection).max_user_amount).to eq 200 }
    it { expect(build(:collection, max_user_amount: 150)).to be_valid }
    it { expect(build(:collection, max_user_amount: 200.01)).not_to be_valid }
    it { expect(build(:collection, max_user_amount: 0)).not_to be_valid }

    context 'when finalized' do
      let(:collection) { create(:collection, finalized_at: Time.zone.now) }

      it { expect(collection.update(max_user_amount: 100)).to be false }
      it { expect(collection.update(name: 'Incasso')).to be true }
    end

    context 'when finalized after it was loaded' do
      it 'reads finalized_at from the database' do
        collection = create(:collection)
        stale = Debit::Collection.find(collection.id)
        collection.update!(finalized_at: Time.zone.now)
        expect(stale.update(max_user_amount: 100)).to be false
      end
    end
  end

  describe '#import_total' do
    before do
      owes(150)
      create(:transaction, collection:, amount: -20, declaration: create(:declaration, :approved))
      create(:transaction, collection:, amount: -30, carried_over: true)
    end

    it { expect(collection.import_total).to eq 150 }
  end

  describe '#cap_summary' do
    let(:collection) { create(:collection, max_user_amount: 100) }

    before do
      stub_const('Debit::Collection::SEPA_FILE_LIMIT', 200)
      owes(150)
      owes(80)
      create(:declaration, :approved, user: owes(120), amount: 50)
      owes(0)
    end

    it 'applies the cap after the declaration credits' do
      expect(collection.cap_summary).to eq(capped_total: 250, carry_over_total: 50, sepa_file_count: 2)
    end

    it { expect(collection.cap_summary(60)).to eq(capped_total: 180, carry_over_total: 120, sepa_file_count: 1) }
  end

  describe '#cap_summary when finalized before the cap existed' do
    before do
      owes(300)
      collection.update!(finalized_at: Time.zone.now)
    end

    it { expect(collection.cap_summary).to include(capped_total: 300, carry_over_total: 0) }
  end

  describe '#suggested_cap' do
    before do
      stub_const('Debit::Collection::SEPA_FILE_LIMIT', 300)
      3.times { owes(150) }
    end

    it { expect(collection.suggested_cap(2)).to eq 200 }
    it { expect(collection.suggested_cap(1)).to eq 100 }

    context 'when the cap is already lower' do
      let(:collection) { create(:collection, max_user_amount: 80) }

      it { expect(collection.suggested_cap(1)).to eq 80 }
    end

    context 'when the cap is not whole euros' do
      let(:collection) { create(:collection, max_user_amount: 120.5) }

      it { expect(collection.suggested_cap(2)).to eq 120.5 }
      it { expect(collection.suggested_cap(1)).to eq 100 }
    end

    context 'when a member has declarations' do
      before { create(:declaration, :approved, user: owes(60), amount: 60) }

      it { expect(collection.suggested_cap(1)).to eq 100 }
    end

    context 'when no cap fits' do
      before { stub_const('Debit::Collection::SEPA_FILE_LIMIT', 1) }

      it { expect(collection.suggested_cap(2)).to be_nil }
    end
  end

  describe 'finalizing' do
    let(:collection) { create(:collection, max_user_amount: 100) }
    let(:user) { create(:mandate).user }

    before do
      owes(300, user:)
      create(:declaration, :approved, user:, amount: 50)
    end

    it 'pays the cap after the declaration credits' do
      collection.finalize!
      expect(collection.transactions.where(user:).sum(:amount)).to eq 100
    end

    it 'carries over the rest' do
      collection.finalize!
      expect(collection.transactions.carried_over.sole).to have_attributes(
        user:, amount: -150, description: 'Doorgeschoven naar volgende incasso'
      )
    end

    it 'has as many SEPA files as summarized' do
      file_count = collection.cap_summary[:sepa_file_count]
      collection.finalize!
      expect(collection.to_sepa.size).to eq file_count
    end

    it { expect { collection.finalize! }.not_to(change(collection, :cap_summary)) }

    context 'when a negative declaration pushes a member over the cap' do
      let(:charged) { create(:mandate).user }

      before do
        owes(80, user: charged)
        create(:declaration, :approved, user: charged, amount: -50)
      end

      it 'caps it and carries over the rest' do
        collection.finalize!
        expect(collection.transactions.where(user: charged).sum(:amount)).to eq 100
      end

      it { expect(collection.cap_summary[:carry_over_total]).to eq 180 }
    end

    context 'when a member stays under the cap' do
      before { owes(80, user: create(:mandate).user) }

      it { expect { collection.finalize! }.to(change { collection.transactions.carried_over.count }.by(1)) }
    end

    context 'when the sepa cannot be generated' do
      before { owes(10) } # user without mandate

      it { expect { collection.finalize! }.not_to(change { collection.transactions.carried_over.count }) }
    end
  end

  describe 'carrying in' do
    let(:previous) { create(:collection) }
    let(:user) { create(:mandate).user }

    before do
      create(:transaction, collection: previous, user:, amount: 300)
      previous.finalize!
    end

    it 'adds what was carried over to the next collection' do
      expect(create(:collection).transactions.sole).to have_attributes(
        user:, amount: 100, description: 'Niet geïncasseerd vorige incasso',
        carried_over_from: previous.transactions.carried_over.sole
      )
    end

    it 'carries a line in only once' do
      create(:collection)
      expect(create(:collection).transactions).to be_empty
    end

    it 'carries it in again when the next collection is deleted' do
      create(:collection).destroy!
      expect(create(:collection).transactions.size).to eq 1
    end

    it 'counts what was carried in for the next cap' do
      next_collection = create(:collection)
      create(:transaction, collection: next_collection, user:, amount: 150)
      expect(next_collection.cap_summary).to include(capped_total: 200, carry_over_total: 50)
    end
  end
end
