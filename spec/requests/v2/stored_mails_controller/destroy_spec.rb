require 'rails_helper'

describe V2::StoredMailsController do
  describe 'DELETE /stored_mails/:id', version: 2 do
    it_behaves_like 'a destroyable and permissible model' do
      let(:record) { create(:stored_mail) }
      let(:record_url) { "/v2/stored_mails/#{record.id}" }
      let(:record_permission) { 'stored_mail.destroy' }
    end
  end
end
