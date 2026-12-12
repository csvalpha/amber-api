require 'rails_helper'

describe V2::ActivitiesController do
  describe 'DELETE /activities/:id', version: 2 do
    it_behaves_like 'a destroyable and permissible model' do
      let(:record) { create(:activity) }
      let(:record_url) { "/v2/activities/#{record.id}" }
      let(:record_permission) { 'activity.destroy' }
    end
  end
end
