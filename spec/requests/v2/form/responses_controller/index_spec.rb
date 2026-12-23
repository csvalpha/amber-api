require 'rails_helper'

describe V2::Form::ResponsesController do
  describe 'GET /form/responses', version: 2 do
    let(:records) { create_list(:response, 3) }
    let(:record_url) { '/v2/form/responses' }
    let(:record_permission) { 'form/response.read' }
    let(:request) { get(record_url) }

    it_behaves_like 'a permissible model'
    it_behaves_like 'an indexable model'
  end
end
