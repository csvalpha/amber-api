require 'rails_helper'

describe V1::MailAliasesController do
  describe 'GET /mail_aliases', version: 1 do
    let(:records) { create_list(:mail_alias, 3, :with_group) }
    let(:record_url) { '/v1/mail_aliases' }
    let(:record_permission) { 'mail_alias.read' }
    let(:request) { get(record_url) }

    it_behaves_like 'an indexable model'
    it_behaves_like 'a searchable model', %i[email description]

    describe 'sorting on smtp_enabled' do
      subject(:request) { get("#{record_url}?sort=-smtp_enabled,email") }

      include_context 'when authenticated' do
        let(:user) { create(:user, user_permission_list: [record_permission]) }
      end

      # Created first and sorted first on email, so only the smtp_enabled sort puts smtp_alias first
      let(:other_alias) { create(:mail_alias, :with_group, email: 'a@test.csvalpha.nl', smtp_enabled: false) }
      let(:smtp_alias) { create(:mail_alias, :with_group, email: 'b@test.csvalpha.nl', smtp_enabled: true) }

      before { other_alias && smtp_alias }

      it { expect(json_object_ids).to eq [smtp_alias.id, other_alias.id] }
    end
  end
end
