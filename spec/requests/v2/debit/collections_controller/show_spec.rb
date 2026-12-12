require 'rails_helper'

describe V2::Debit::CollectionsController do
  describe 'GET /debit/collections/:id', version: 2 do
    let(:record) { create(:collection) }
    let(:record_url) { "/v2/debit/collections/#{record.id}" }
    let(:record_permission) { 'debit/collection.read' }

    it_behaves_like 'a permissible model'
  end
end
