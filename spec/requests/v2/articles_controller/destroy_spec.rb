require 'rails_helper'

describe V2::ArticlesController do
  describe 'DELETE /articles/:id', version: 2 do
    let(:record) { create(:article) }
    let(:record_url) { "/v2/articles/#{record.id}" }
    let(:record_permission) { 'article.destroy' }

    it_behaves_like 'a destroyable and permissible model'
  end
end
