require 'rails_helper'

describe V2::MembershipsController do
  describe 'DELETE /memberships/:id', version: 2 do
    let(:record) { create(:membership) }
    let(:record_url) { "/v2/memberships/#{record.id}" }
    let(:record_permission) { 'membership.destroy' }

    it_behaves_like 'a destroyable and permissible model'
  end
end
