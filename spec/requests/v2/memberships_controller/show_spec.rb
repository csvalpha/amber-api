require 'rails_helper'

describe V2::MembershipsController do
  describe 'GET /memberships/:id', version: 2 do
    let(:record) { create(:membership) }
    let(:record_url) { "/v2/memberships/#{record.id}" }
    let(:record_permission) { 'membership.read' }

    # A record outside the policy scope is not found (v1: 403)
    it_behaves_like 'a permissible model', hidden_response: '404 Not Found'
  end
end
