require 'rails_helper'

RSpec.describe V1::Debit::CollectionResource, type: :resource do
  let(:user) { create(:user) }
  let(:context) { { user: } }
  let(:collection) { create(:collection) }
  let(:resource) { described_class.new(collection, context) }

  describe '#creatable_fields' do
    it { expect(described_class.creatable_fields(context)).to match_array(%i[name date import_file max_user_amount]) }
  end

  describe '#sortable_fields' do
    subject(:sortable_fields) { described_class.sortable_fields(context) }

    it { expect(sortable_fields).to include(:name, :date, :max_user_amount) }

    it do
      expect(sortable_fields).not_to include(:import_total, :capped_total, :carry_over_total, :sepa_file_count,
                                             :pending_declaration_credits, :import_file)
    end
  end

  describe '#fetchable_fields' do
    it { expect(resource.fetchable_fields).to include(:finalized_at, :pending_declaration_credits) }
    it { expect(resource.fetchable_fields).not_to include(:import_file) }
  end

  describe '#pending_declaration_credits' do
    let(:declaration) { create(:declaration, :approved, amount: 10) }
    let(:other_declaration) { create(:declaration, :approved, amount: 40) }
    let(:own_credit) do
      { declaration_id: declaration.id, user_id: declaration.user_id, user_name: declaration.user.full_name,
        description: declaration.description, amount: 10 }
    end
    let(:other_credit) do
      { declaration_id: other_declaration.id, user_id: other_declaration.user_id,
        user_name: other_declaration.user.full_name, description: other_declaration.description, amount: 15 }
    end

    before do
      create(:transaction, collection:, user: declaration.user, amount: 25)
      create(:transaction, collection:, user: other_declaration.user, amount: 15)
    end

    context 'when user can read all transactions' do
      let(:user) { create(:user, user_permission_list: ['debit/transaction.read']) }

      it { expect(resource.pending_declaration_credits).to eq [own_credit, other_credit] }
    end

    context 'when user can only read collections' do
      let(:user) { declaration.user }

      it { expect(resource.pending_declaration_credits).to eq [own_credit] }
    end

    context 'when user has no approved declarations' do
      it { expect(resource.pending_declaration_credits).to eq [] }
    end

    context 'when requested by an application' do
      let(:context) { { user: nil, application: create(:application) } }

      it { expect(resource.pending_declaration_credits).to eq [] }
    end

    context 'when collection is finalized' do
      before { collection.update!(finalized_at: Time.zone.now) }

      context 'when user can read all transactions' do
        let(:user) { create(:user, user_permission_list: ['debit/transaction.read']) }

        it { expect(resource.pending_declaration_credits).to eq [] }
      end

      context 'when user has approved declarations' do
        let(:user) { declaration.user }

        it { expect(resource.pending_declaration_credits).to eq [] }
      end
    end
  end
end
