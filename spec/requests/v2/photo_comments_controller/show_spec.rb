require 'rails_helper'

describe V2::PhotoCommentsController do
  describe 'GET /photo_comments/:id', version: 2 do
    it_behaves_like 'a permissible model', hidden_response: '404 Not Found' do
      include_context 'when member'

      let(:record) { create(:photo_comment) }
      let(:record_url) { "/v2/photo_comments/#{record.id}" }
      let(:record_permission) { 'photo_comment.read' }
    end
  end
end
