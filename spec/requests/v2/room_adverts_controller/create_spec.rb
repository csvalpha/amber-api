require 'rails_helper'

describe V2::RoomAdvertsController do
  describe 'POST /room_adverts/:id', version: 2 do
    let(:record) { build_stubbed(:room_advert) }
    let(:record_url) { '/v2/room_adverts' }
    let(:record_permission) { 'room_advert.create' }

    it_behaves_like 'a creatable and permissible model' do
      let(:invalid_attributes) { { house_name: '' } }
    end

    it_behaves_like 'a creatable model with author'
  end
end
