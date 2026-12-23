require 'rails_helper'

describe V2::Forum::CategoriesController do
  describe 'POST /forum/categories', version: 2 do
    it_behaves_like 'a creatable and permissible model' do
      let(:record) { build(:category) }
      let(:record_url) { '/v2/forum/categories' }
      let(:record_permission) { 'forum/category.create' }
      let(:invalid_attributes) { { name: '' } }
    end
  end
end
