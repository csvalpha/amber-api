require 'rails_helper'

describe V2::UsersController, version: 2 do
  include_context 'when authenticated' do
    let(:user) { create(:user, user_permission_list: permissions) }
  end

  let(:permissions) { %w[user.read] }

  describe 'GET /v2/users?filter[me]=true&include=...' do
    let(:included_ids) { last_json['included'].to_a.map { |record| record['id'].to_i } }

    before { Bullet.enable = false }
    after { Bullet.enable = true }

    context 'when including permissions' do
      let(:active_group) { create(:group, permission_list: %w[article.create]) }
      let(:former_group) { create(:group, permission_list: %w[vacancy.create]) }

      before do
        create(:membership, user:, group: active_group)
        create(:membership, user:, group: former_group, start_date: 2.years.ago, end_date: 1.year.ago)
        get('/v2/users?filter[me]=true&include=permissions')
      end

      it 'includes the permissions of the user and of their current groups' do
        expect(last_json['included'].map { |record| record['attributes']['name'] })
          .to contain_exactly('user.read', 'article.create')
      end
    end

    context 'when including group mail aliases' do
      let(:active_group) { create(:group) }
      let!(:mail_alias) { create(:mail_alias, :with_group, group: active_group) }

      before do
        create(:mail_alias, :with_group)
        create(:membership, user:, group: active_group)
        get('/v2/users?filter[me]=true&include=group_mail_aliases')
      end

      it { expect(included_ids).to contain_exactly(mail_alias.id) }
    end
  end

  describe 'PUT /v2/users/:id with user_permissions' do
    let(:record) { create(:user) }
    let(:permission) { create(:permission, name: 'poll.destroy') }

    before do
      put("/v2/users/#{record.id}", data: {
            id: record.id, type: 'users',
            relationships: { user_permissions: { data: [{ type: 'permissions', id: permission.id }] } }
          })
    end

    context 'when managing users' do
      let(:permissions) { %w[user.update] }

      it { expect(record.reload.user_permissions).to contain_exactly(permission) }
    end

    context 'when updating themselves' do
      let(:record) { user }
      let(:permissions) { [] }

      it 'can not grant themselves permissions' do
        expect(record.reload.user_permissions).to be_empty
      end
    end
  end
end
