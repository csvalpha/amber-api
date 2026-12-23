require 'rails_helper'

describe V2::Form::ResponsesController do
  describe 'GET /form/responses/:id', version: 2 do
    # A record outside the policy scope is not found (v1: 403)
    it_behaves_like 'a permissible model', hidden_response: '404 Not Found' do
      let(:record) { create(:response) }
      let(:record_url) { "/v2/form/responses/#{record.id}" }
      let(:record_permission) { 'form/response.read' }
    end
  end
end
