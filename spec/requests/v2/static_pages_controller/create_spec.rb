require 'rails_helper'

describe V2::StaticPagesController do
  describe 'POST /static_pages/:id', version: 2 do
    let(:record) { build_stubbed(:static_page) }
    let(:record_url) { '/v2/static_pages' }
    let(:record_permission) { 'static_page.create' }

    it_behaves_like 'a creatable and permissible model' do
      let(:invalid_attributes) { { title: '' } }
    end
  end
end
