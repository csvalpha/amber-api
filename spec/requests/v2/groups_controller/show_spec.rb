require 'rails_helper'

describe V2::GroupsController do
  describe 'GET /groups/:id', version: 2 do
    let(:record) { create(:group) }
    let(:record_url) { "/v2/groups/#{record.id}" }
    let(:record_permission) { 'group.read' }

    # A record outside the policy scope is not found (v1: 403)
    it_behaves_like 'a permissible model', hidden_response: '404 Not Found'
  end
end
