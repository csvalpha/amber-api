require 'rails_helper'

describe V2::PhotosController do
  describe 'DELETE /photos/:id', version: 2 do
    it_behaves_like 'a destroyable and permissible model' do
      let(:record) { create(:photo) }
      let(:record_url) { "/v2/photos/#{record.id}" }
      let(:record_permission) { 'photo.destroy' }
    end
  end
end
