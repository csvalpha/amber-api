require 'rails_helper'

describe V2::PhotoCommentsController do
  describe 'DELETE /photo_comments/:id', version: 2 do
    it_behaves_like 'a destroyable and permissible model' do
      let(:record) { create(:photo_comment) }
      let(:record_url) { "/v2/photo_comments/#{record.id}" }
      let(:record_permission) { 'photo_comment.destroy' }
    end
  end
end
