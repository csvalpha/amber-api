require 'rails_helper'

describe V1::Debit::CollectionsController do
  describe 'GET /debit/collections/:id/sepa', version: 1 do
    let(:record) { create(:collection) }
    let(:record_url) { "/v1/debit/collections/#{record.id}/sepa" }
    let(:record_permission) { 'debit/collection.create' }
    let(:request) { get(record_url) }

    context 'when unauthorized' do
      it_behaves_like '401 Unauthorized'
    end

    context 'when authenticated' do
      include_context 'when authenticated' do
        let(:user) { create(:user) }
      end

      it_behaves_like '403 Forbidden'
    end

    context 'when with permission' do
      include_context 'when authenticated' do
        let(:user) { create(:user, user_permission_list: [record_permission]) }
      end

      context 'when on non existing collection' do
        let(:record_url) { "/v1/debit/collections/#{record.id + 1}/sepa" }

        it_behaves_like '404 Not Found'
      end

      context 'when without transactions' do
        it_behaves_like '404 Not Found'
      end

      context 'when without mandate' do
        before do
          create(:transaction, collection: record)
        end

        it_behaves_like '422 Unprocessable Content'
      end

      context 'when with transaction and mandate' do
        let(:transaction) { create(:transaction, collection: record) }

        before { create(:mandate, user: transaction.user) }

        context 'when the collection is not finalized' do
          it_behaves_like '422 Unprocessable Content'
        end

        context 'when the collection is finalized' do
          before { record.update!(finalized_at: Time.zone.now) }

          it_behaves_like '200 OK'

          it { expect { request }.not_to(change { record.transactions.count }) }
          it { expect { request }.not_to(change { record.reload.updated_at }) }

          it 'exports the outstanding credits to Nextcloud five minutes later' do
            Timecop.freeze do
              request
              expect(OutstandingCreditsExportJob).to have_been_enqueued.with(record).at(5.minutes.from_now)
            end
          end

          it 'still sends the files when the export can not be queued' do
            allow(OutstandingCreditsExportJob).to receive(:set).and_raise(RedisClient::CannotConnectError)
            expect(request.status).to eq 200
          end

          it 'reports when the export can not be queued' do
            allow(OutstandingCreditsExportJob).to receive(:set).and_raise(RedisClient::CannotConnectError)
            allow(Sentry).to receive(:capture_exception)
            request
            expect(Sentry).to have_received(:capture_exception)
          end
        end
      end
    end
  end
end
