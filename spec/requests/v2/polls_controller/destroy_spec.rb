require 'rails_helper'

describe V2::PollsController do
  describe 'DELETE /polls/:id', version: 2 do
    it_behaves_like 'a destroyable and permissible model' do
      let(:record) { create(:poll) }
      let(:record_url) { "/v2/polls/#{record.id}" }
      let(:record_permission) { 'poll.destroy' }
    end
  end
end
