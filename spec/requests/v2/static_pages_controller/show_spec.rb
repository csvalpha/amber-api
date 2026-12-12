require 'rails_helper'

describe V2::StaticPagesController do
  describe 'GET /static_pages/:slug', version: 2 do
    subject(:request) { get(record_url) }

    let(:record) { create(:static_page) }
    let(:record_url) { "/v2/static_pages/#{record.slug}" }
    let(:public_record) { create(:static_page, :public) }
    let(:public_record_url) { "/v2/static_pages/#{public_record.slug}" }
    let(:record_permission) { 'static_page.read' }

    it_behaves_like 'a publicly visible model', hidden_response: '404 Not Found'
  end
end
