require 'rails_helper'

RSpec.describe V2::Debit::CollectionResource, type: :graphiti_resource do
  let(:current_user) { create(:user, user_permission_list: %w[debit/collection.read debit/transaction.read]) }
  let(:collection) { create(:collection) }
  let(:rendered) do
    params[:filter] = { id: collection.id.to_s }
    JSON.parse(described_class.all(params).to_jsonapi)['data'].first['attributes']
  end

  describe 'pending_declaration_credits' do
    let(:declaration) { create(:declaration, :approved, amount: 10) }
    let(:other_declaration) { create(:declaration, :approved, amount: 5) }

    before do
      create(:transaction, collection:, user: declaration.user, amount: 25)
      create(:transaction, collection:, user: other_declaration.user, amount: 25)
    end

    it 'lists the declarations the collection will settle' do
      expect(rendered['pending_declaration_credits']).to include(
        { 'declaration_id' => declaration.id, 'user_id' => declaration.user_id,
          'user_name' => declaration.user.full_name, 'description' => declaration.description,
          'amount' => '10.0' }
      )
    end

    it { expect(rendered['pending_declaration_credits'].size).to eq 2 }

    context 'when the current user can not read all transactions' do
      let(:current_user) { create(:user, user_permission_list: %w[debit/collection.read]) }

      it 'lists none of the credits of others' do
        expect(rendered['pending_declaration_credits']).to be_empty
      end

      context 'when one of the credits is their own' do
        let(:current_user) { create(:user, user_permission_list: %w[debit/collection.read]) }
        let(:declaration) { create(:declaration, :approved, amount: 10, user: current_user) }

        it { expect(rendered['pending_declaration_credits'].pluck('declaration_id')).to eq [declaration.id] }
      end
    end
  end

  describe 'import_file' do
    it { expect(rendered.keys).not_to include('import_file') }
  end

  describe 'sorting on a computed total' do
    it 'is refused' do
      params[:sort] = 'capped_total'
      expect { described_class.all(params).to_jsonapi }.to raise_error(Graphiti::Errors::InvalidAttributeAccess)
    end
  end
end
