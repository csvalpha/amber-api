require 'rails_helper'

describe V2::Debit::TransactionsController do
  describe 'GET /debit/transactions', version: 2 do
    let(:records) { create_list(:transaction, 3) }
    let(:record_url) { '/v2/debit/transactions' }
    let(:record_permission) { 'debit/transaction.read' }
    let(:request) { get(record_url) }

    it_behaves_like 'an indexable model'
    it_behaves_like 'a searchable model', %i[description]

    describe 'user' do
      context 'when authenticated' do
        include_context 'when authenticated' do
          let(:user) { records.first.user }
        end

        it_behaves_like '200 OK'

        it { expect(json_object_ids).to contain_exactly(records.first.id) }

        context 'when filtering on another user' do
          subject(:request) { get("#{record_url}?filter[user_id]=#{records.second.user_id}") }

          it_behaves_like '200 OK'

          it { expect(json_object_ids).to be_empty }
        end
      end

      context 'when with permission' do
        include_context 'when authenticated' do
          let(:user) do
            create(:user, user_permission_list: ['debit/transaction.read'])
          end
        end

        before { records }

        it_behaves_like '200 OK'

        it { expect(json_object_ids).to match_array(records.map(&:id)) }
      end
    end

    describe 'when authenticated' do
      include_context 'when authenticated' do
        let(:user) { create(:user, user_permission_list: [record_permission]) }
      end

      context 'when filtering on collection' do
        subject(:request) do
          get("#{record_url}?filter[collection_id]=#{records.first.collection_id},#{records.second.collection_id}")
        end

        it { expect(json_object_ids).to contain_exactly(records.first.id, records.second.id) }
      end

      context 'when filtering on user and collection' do
        let(:other_transaction) { create(:transaction, user: records.first.user) }

        subject(:request) do
          first = records.first
          get("#{record_url}?filter[user_id]=#{first.user_id}&filter[collection_id]=#{first.collection_id}")
        end

        before { other_transaction }

        it { expect(json_object_ids).to contain_exactly(records.first.id) }
      end

      context 'when filtering on the relationship name instead of the foreign key' do
        subject(:request) { get("#{record_url}?filter[user]=#{records.first.user_id}") }

        it_behaves_like '400 Bad Request'

        it { expect(json['errors'].first['detail']).to include 'user_id' }
      end

      context 'when filtering on the relationship name of an included relationship' do
        subject(:request) { get("#{record_url}?filter[collection]=#{records.first.collection_id}&include=collection") }

        it_behaves_like '400 Bad Request'
      end

      context 'when filtering on a relationship attribute' do
        subject(:request) do
          get("#{record_url}?filter[collection][id]=#{records.first.collection_id}&include=collection")
        end

        it_behaves_like '200 OK'
      end
    end
  end
end
