require 'rails_helper'

describe V2::StoredMailsController do
  describe 'GET /stored_mails/:id', version: 2 do
    it_behaves_like 'a permissible model', hidden_response: '404 Not Found' do
      let(:record) { create(:stored_mail) }
      let(:record_url) { "/v2/stored_mails/#{record.id}" }
      let(:record_permission) { 'stored_mail.read' }
    end
  end
end
