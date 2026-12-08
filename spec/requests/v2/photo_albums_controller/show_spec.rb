require 'rails_helper'

describe V2::PhotoAlbumsController do
  describe 'GET /photo_albums/:id', version: 2 do
    let(:record) { create(:photo_album) }
    let(:record_url) { "/v2/photo_albums/#{record.id}" }
    let(:record_permission) { 'photo_album.read' }

    subject(:request) { get(record_url) }

    it_behaves_like 'a publicly visible model', hidden_response: '404 Not Found' do
      include_context 'when member'

      let(:public_record) { create(:photo_album, :public) }
      let(:public_record_url) { "/v2/photo_albums/#{public_record.id}" }
    end

    context 'when alumni' do
      include_context 'when alumni'

      context 'with a members album from around their membership' do
        let(:record) { create(:photo_album, date: 5.years.ago) }

        it_behaves_like '200 OK'
      end

      context 'with a recent alumni album' do
        let(:record) { create(:photo_album, :alumni, date: 1.month.ago) }

        it_behaves_like '200 OK'
      end

      context 'with a recent members album' do
        let(:record) { create(:photo_album, date: 1.month.ago) }

        it_behaves_like '404 Not Found'
      end
    end
  end
end
