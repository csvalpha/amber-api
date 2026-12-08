require 'rails_helper'

describe V2::ActivitiesController do
  describe 'GET /activities/:id', version: 2 do
    subject(:request) { get(record_url) }

    let(:record) { create(:activity) }
    let(:record_url) { "/v2/activities/#{record.id}" }
    let(:public_record) { create(:activity, :public) }
    let(:public_record_url) { "/v2/activities/#{public_record.id}" }
    let(:record_permission) { 'activity.read' }

    it_behaves_like 'a publicly visible model', hidden_response: '404 Not Found'
  end
end
