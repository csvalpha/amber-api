require 'rails_helper'

describe V2::PhotoAlbumsController do
  describe 'DELETE /photo_albums/:id', version: 2 do
    let(:record) { create(:photo_album) }
    let(:record_url) { "/v2/photo_albums/#{record.id}" }
    let(:record_permission) { 'photo_album.destroy' }

    it_behaves_like 'a destroyable and permissible model'
  end
end
