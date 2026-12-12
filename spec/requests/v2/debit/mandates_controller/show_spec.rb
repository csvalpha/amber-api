require 'rails_helper'

describe V2::Debit::MandatesController do
  describe 'GET /debit/mandates/:id', version: 2 do
    let(:record) { create(:mandate) }
    let(:record_url) { "/v2/debit/mandates/#{record.id}" }
    let(:record_permission) { 'debit/mandate.read' }

    it_behaves_like 'a permissible model', hidden_response: '404 Not Found'
  end
end
