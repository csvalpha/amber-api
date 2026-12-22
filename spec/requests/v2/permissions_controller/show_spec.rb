require 'rails_helper'

describe V2::PermissionsController do
  describe 'GET /permissions/:id', version: 2 do
    let(:record) { create(:permission) }
    let(:record_url) { "/v2/permissions/#{record.id}" }
    let(:record_permission) { 'permission.read' }
    let(:valid_request) { get(record_url) }

    # A record outside the policy scope is not found (v1: 403)
    it_behaves_like 'a permissible model', hidden_response: '404 Not Found'
  end
end
