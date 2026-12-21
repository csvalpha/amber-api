require 'rails_helper'

describe V2::ActivitiesController do
  describe 'GET /activities', version: 2 do
    let(:records) { create_list(:activity, 7, :with_form) }
    let(:record_url) { '/v2/activities' }
    let(:record_permission) { 'activity.read' }

    subject(:request) { get(record_url) }

    it_behaves_like 'an indexable model'
    it_behaves_like 'a searchable model', %i[title description location]
    it_behaves_like 'a publicly visible index request' do
      let(:model_name) { :activity }
    end

    describe 'sortable attributes' do
      context 'when valid' do
        let(:record_url) { '/v2/activities?sort=-form_respond_until' }

        it_behaves_like '200 OK'
      end

      context 'when invalid' do
        let(:record_url) { '/v2/activities?sort=unknown' }

        it_behaves_like '400 Bad Request'
      end
    end

    describe 'filters' do
      context 'when with a value of the wrong type' do
        let(:record_url) { '/v2/activities?filter[id]=abc' }

        it_behaves_like '400 Bad Request'

        it { expect(json['errors'].first['detail']).to eq 'id must be a valid integer_id' }
      end
    end
  end
end
