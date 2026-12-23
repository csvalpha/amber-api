require 'rails_helper'

describe V2::Debit::CollectionsController do
  describe 'GET /debit/collections/:id', version: 2 do
    let(:record) { create(:collection) }
    let(:record_url) { "/v2/debit/collections/#{record.id}" }
    let(:record_permission) { 'debit/collection.read' }

    # A record outside the policy scope is not found (v1: 403)
    it_behaves_like 'a permissible model', hidden_response: '404 Not Found'

    describe 'cap summary' do
      let(:request) { get(record_url) }
      let(:cap_fields) { %w[import_total capped_total carry_over_total sepa_file_count] }

      before { create(:transaction, collection: record, amount: 250) }

      context 'when with update permission' do
        include_context 'when authenticated' do
          let(:user) { create(:user, user_permission_list: %w[debit/collection.read debit/collection.update]) }
        end

        it { expect(json['data']['attributes']).to include(*cap_fields) }
        it { expect(json['data']['attributes']['import_total']).to eq '250.0' }
        it { expect(json['data']['attributes']['capped_total']).to eq '200.0' }
        it { expect(json['data']['attributes']['carry_over_total']).to eq '50.0' }
        it { expect(json['data']['attributes']['sepa_file_count']).to eq 1 }
        it { expect(json['data']['attributes']['max_user_amount']).to eq '200.0' }
      end

      context 'when only with read permission' do
        include_context 'when authenticated' do
          let(:user) { create(:user, user_permission_list: [record_permission]) }
        end

        it { expect(json['data']['attributes'].keys & cap_fields).to be_empty }
        it { expect(json['data']['attributes']).to include('max_user_amount') }
      end
    end
  end
end
