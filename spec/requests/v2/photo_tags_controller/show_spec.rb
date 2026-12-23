require 'rails_helper'

describe V2::PhotoTagsController do
  describe 'GET /photo_tags/:id', version: 2 do
    # A record outside the policy scope is not found (v1: 403)
    it_behaves_like 'a permissible model', hidden_response: '404 Not Found' do
      let(:record) { create(:photo_tag) }
      let(:record_url) { "/v2/photo_tags/#{record.id}" }
      let(:record_permission) { 'photo_tag.read' }
    end
  end
end
