require 'rails_helper'

describe V2::UsersController do
  describe 'DELETE /users/:id', version: 2 do
    let(:record) { create(:user) }
    let(:record_url) { "/v2/users/#{record.id}" }

    subject(:request) { delete(record_url) }

    it_behaves_like '404 Not Found'
  end
end
