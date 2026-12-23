require 'rails_helper'

describe V2::ArticlesController do
  describe 'GET /articles/:id', version: 2 do
    subject(:request) { get(record_url) }

    let(:record) { create(:article) }
    let(:record_url) { "/v2/articles/#{record.id}" }
    let(:record_permission) { 'article.read' }
    let(:public_record) { create(:article, :public) }
    let(:public_record_url) { "/v2/articles/#{public_record.id}" }

    it_behaves_like 'a publicly visible model', hidden_response: '404 Not Found'
  end
end
