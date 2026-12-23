require 'rails_helper'

describe V2::StoredMailsController do
  describe 'GET /stored_mails', version: 2 do
    let(:request) { get(record_url) }
    let(:record_url) { '/v2/stored_mails' }
    let(:records) { create_list(:stored_mail, 3) }
    let(:record_permission) { 'stored_mail.read' }

    before { Bullet.enable = false }

    after { Bullet.enable = true }

    it_behaves_like 'an indexable model'

    describe 'when user is moderator' do
      include_context 'when authenticated' do
        let(:user) { create(:user) }
      end

      let(:moderator_group) { create(:group, users: [user]) }
      let(:mail_alias) do
        create(:mail_alias, :with_group, :with_moderator,
               moderator_group:)
      end

      before do
        create(:stored_mail)
        create_list(:stored_mail, 2, mail_alias:)
        Bullet.enable = false
      end

      after { Bullet.enable = true }

      it_behaves_like '200 OK'

      it { expect(json['data'].count).to eq 2 }
    end

    describe 'sort on received_at' do
      include_context 'when authenticated' do
        let(:user) { create(:user, user_permission_list: [record_permission]) }
      end

      # The received_at column stays empty for new mails, they are sorted on when they were stored
      let!(:older) { create(:stored_mail, received_at: nil, created_at: 2.days.ago) }
      let!(:newer) { create(:stored_mail, received_at: nil, created_at: 1.day.ago) }

      it 'sorts on when the mail came in' do
        get("#{record_url}?sort=-received_at")
        expect(last_ids).to eq([newer.id, older.id])
      end
    end
  end
end
