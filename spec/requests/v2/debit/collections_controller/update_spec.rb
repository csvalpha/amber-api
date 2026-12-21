require 'rails_helper'

describe V2::Debit::CollectionsController do
  describe 'PUT /debit/collections/:id', version: 2 do
    let(:record) { create(:collection) }
    let(:record_url) { "/v2/debit/collections/#{record.id}" }

    let(:record_permission) { 'debit/collection.update' }

    it_behaves_like 'an updatable and permissible model' do
      let(:invalid_attributes) { { date: '' } }
    end

    context 'when with permission' do
      include_context 'when authenticated' do
        let(:user) { create(:user, user_permission_list: [record_permission]) }
      end

      subject(:request) { put(record_url) }

      it { expect { request && record.reload }.not_to(change(record, :author)) }

      describe 'max_user_amount' do
        subject(:request) do
          put(record_url, data: { id: record.id, type: record_type(record),
                                  attributes: { max_user_amount: amount } })
        end

        let(:amount) { 150 }

        it_behaves_like '200 OK'

        it { expect { request }.to(change { record.reload.max_user_amount }.to(150)) }

        context 'when above 200' do
          let(:amount) { 250 }

          it_behaves_like '422 Unprocessable Content'
        end

        context 'when null' do
          let(:record) { create(:collection, max_user_amount: 150) }
          let(:amount) { nil }

          it { expect { request }.to(change { record.reload.max_user_amount }.to(CollectionCap::MAX_USER_AMOUNT)) }
        end

        context 'when finalized' do
          before { record.update!(finalized_at: Time.zone.now) }

          it_behaves_like '422 Unprocessable Content'
        end
      end
    end
  end
end
