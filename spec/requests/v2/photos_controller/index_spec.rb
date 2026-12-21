require 'rails_helper'

describe V2::PhotosController do
  describe 'GET /photos', version: 2 do
    let(:records) { create_list(:photo, 3) }
    let(:record_url) { '/v2/photos' }
    let(:record_permission) { 'photo.read' }
    let(:request) { get(record_url) }

    it_behaves_like 'an indexable model' do
      include_context 'when member'
    end

    # v2 serves photos to visitors too: the policy scope limits them to public albums
    context 'when not authenticated' do
      let!(:public_photo) { create(:photo, :public) }

      before { create(:photo) }

      it_behaves_like '200 OK'

      it { expect(json_object_ids).to contain_exactly(public_photo.id) }
    end

    context 'when authenticated without a membership' do
      include_context 'when authenticated' do
        let(:user) { create(:user, user_permission_list: [record_permission]) }
      end

      let!(:public_photo) { create(:photo, :public) }

      before { records }

      it { expect(json_object_ids).to contain_exactly(public_photo.id) }
    end
  end
end
