require 'rails_helper'

describe V2::StoredMailsController do
  describe 'POST /stored_mails/:id/reject', version: 2 do
    it_behaves_like 'a destroyable and permissible model' do
      let(:request) { perform_enqueued_jobs { post(record_url) } }
      let(:record) { create(:stored_mail) }
      let(:record_url) { "/v2/stored_mails/#{record.id}/reject" }
      let(:record_permission) { 'stored_mail.destroy' }
    end
  end
end
