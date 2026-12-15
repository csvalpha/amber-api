require 'rails_helper'

describe V1::Debit::CollectionsController do
  describe 'GET /debit/collections/:id/suggested_cap', version: 1 do
    let(:record) { create(:collection) }
    let(:files) { 1 }
    let(:record_url) { "/v1/debit/collections/#{record.id}/suggested_cap?files=#{files}" }
    let(:record_permission) { 'debit/collection.update' }
    let(:request) { get(record_url) }

    before do
      stub_const('Debit::Collection::SEPA_FILE_LIMIT', 300)
      create_list(:transaction, 3, collection: record, amount: 150)
    end

    context 'when unauthorized' do
      it_behaves_like '401 Unauthorized'
    end

    context 'when authenticated' do
      include_context 'when authenticated' do
        let(:user) { create(:user, user_permission_list: ['debit/collection.read']) }
      end

      it_behaves_like '403 Forbidden'
    end

    context 'when with permission' do
      include_context 'when authenticated' do
        let(:user) { create(:user, user_permission_list: [record_permission]) }
      end

      it_behaves_like '200 OK'

      it do
        expect(json).to eq('cap' => '100.0', 'capped_total' => '300.0', 'carry_over_total' => '150.0',
                           'sepa_file_count' => 1)
      end

      context 'when the cap already fits' do
        let(:files) { 2 }

        it { expect(json['cap']).to eq '200.0' }
      end

      context 'when files is not a positive number' do
        let(:files) { 'abc' }

        it_behaves_like '422 Unprocessable Content'
      end

      context 'when no cap fits' do
        before { stub_const('Debit::Collection::SEPA_FILE_LIMIT', 1) }

        it_behaves_like '422 Unprocessable Content'
      end

      context 'when finalized' do
        before { record.update!(finalized_at: Time.zone.now) }

        it_behaves_like '422 Unprocessable Content'
      end

      context 'when on non existing collection' do
        let(:record_url) { "/v1/debit/collections/#{record.id + 1}/suggested_cap?files=1" }

        it_behaves_like '404 Not Found'
      end
    end
  end
end
