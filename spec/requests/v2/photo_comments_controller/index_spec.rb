require 'rails_helper'

describe V2::PhotoCommentsController do
  describe 'GET /photo_comments', version: 2 do
    let(:records) { create_list(:photo_comment, 3) }
    let(:record_url) { '/v2/photo_comments' }
    let(:record_permission) { 'photo_comment.read' }
    let(:request) { get(record_url) }

    it_behaves_like 'an indexable model' do
      include_context 'when member'
    end
  end
end
