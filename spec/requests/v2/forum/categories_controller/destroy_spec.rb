require 'rails_helper'

describe V2::Forum::CategoriesController do
  describe 'DELETE /forum/categories/:id', version: 2 do
    let(:record) { create(:category) }
    let(:record_url) { "/v2/forum/categories/#{record.id}" }
    let(:record_permission) { 'forum/category.destroy' }

    it_behaves_like 'a destroyable and permissible model'
  end
end
