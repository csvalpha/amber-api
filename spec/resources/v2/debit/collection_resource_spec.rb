require 'rails_helper'

RSpec.describe V2::Debit::CollectionResource, type: :graphiti_resource do
  let(:current_user) { create(:user, user_permission_list: %w[debit/collection.read]) }
  let(:collection) { create(:collection) }
  let(:rendered) do
    params[:filter] = { id: collection.id.to_s }
    JSON.parse(described_class.all(params).to_jsonapi)['data'].first['attributes']
  end

  describe 'pending_declaration_credits' do
    let(:declaration) { create(:declaration, :approved, amount: 10) }

    before { create(:transaction, collection:, user: declaration.user, amount: 25) }

    it 'lists the declarations the collection will settle' do
      expect(rendered['pending_declaration_credits']).to eq [{ 'declaration_id' => declaration.id,
                                                               'user_id' => declaration.user_id,
                                                               'description' => declaration.description,
                                                               'amount' => '10.0' }]
    end
  end

  describe 'import_file' do
    it { expect(rendered.keys).not_to include('import_file') }
  end
end
