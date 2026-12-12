require 'rails_helper'

describe V2::Forum::CategoriesController do
  describe 'GET /forum/categories', version: 2 do
    let(:records) { create_list(:category, 3) }
    let(:record_url) { '/v2/forum/categories' }
    let(:record_permission) { 'forum/category.read' }
    let(:request) { get(record_url) }

    it_behaves_like 'a permissible model'
    it_behaves_like 'an indexable model'

    context 'search' do
      before { Bullet.enable = false }

      after { Bullet.enable = true }

      it_behaves_like 'a searchable model', %i[name]
    end
  end
end
