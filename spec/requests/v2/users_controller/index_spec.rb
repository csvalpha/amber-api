require 'rails_helper'

describe V2::UsersController do
  describe 'GET /users', version: 2 do
    let(:records) { create_list(:user, 3) }
    let(:record_url) { '/v2/users' }
    let(:record_permission) { 'user.read' }
    let(:request) { get(record_url) }

    it_behaves_like 'an indexable model'

    context 'search' do
      before { Bullet.enable = false }

      after { Bullet.enable = true }

      it_behaves_like 'a searchable model', %i[email first_name last_name last_name_prefix study]
    end

    context 'when with filter me' do
      include_context 'when authenticated' do
        let(:group) { create(:group) }
        let(:user) { create(:user, groups: [group]) }
      end

      let(:record_url) { '/v2/users?filter[me]=true' }

      it { expect(json_object_ids).to contain_exactly(user.id) }

      context 'when including active groups' do
        let(:record_url) { '/v2/users?filter[me]=true&include=active_groups' }
        let(:user) do
          create(:user, groups: [group],
                        user_permission_list: %w[user.read group.read])
        end

        before { Bullet.enable = false }

        after { Bullet.enable = true }

        it do
          expect(
            json['data'].first['relationships']['active_groups']['data'].first['id'].to_i
          ).to be group.id
        end
      end
    end

    context 'when with filter outstanding' do
      include_context 'when authenticated' do
        let(:user) { create(:user, user_permission_list: %w[user.read debit/transaction.read]) }
      end

      let(:owing) { create(:user) }
      let(:record_url) { '/v2/users?filter[outstanding]=true' }

      before do
        records
        collection = create(:collection)
        create(:transaction, collection:, user: owing, amount: 250)
        create(:transaction, collection:, user: owing, amount: -50, carried_over: true)
        collection.update!(finalized_at: Time.zone.now)
      end

      it { expect(json_object_ids).to contain_exactly(owing.id) }
      it { expect(json['data'].first['attributes']['outstanding_amount']).to eq('50.0') }

      context 'when without debit/transaction.read' do
        include_context 'when authenticated' do
          let(:user) { create(:user, user_permission_list: %w[user.read]) }
        end

        it { expect(json_object_ids).to be_empty }

        context 'when owing yourself' do
          let(:owing) { user }

          it { expect(json_object_ids).to contain_exactly(user.id) }
          it { expect(json['data'].first['attributes']['outstanding_amount']).to eq('50.0') }
        end
      end

      context 'when false' do
        let(:record_url) { '/v2/users?filter[outstanding]=false' }

        it { expect(json_object_ids).to include(owing.id, *records.map(&:id)) }

        it {
          expect(json['data'].find do |u|
            u['id'] == owing.id.to_s
          end['attributes']).to have_key('outstanding_amount')
        }
      end

      context 'when another user without debit/transaction.read reads them' do
        include_context 'when authenticated' do
          let(:user) { create(:user, user_permission_list: %w[user.read]) }
        end

        let(:record_url) { '/v2/users?filter[outstanding]=false' }

        it {
          expect(json['data'].find do |u|
            u['id'] == owing.id.to_s
          end['attributes']).not_to have_key('outstanding_amount')
        }
      end
    end
  end
end
