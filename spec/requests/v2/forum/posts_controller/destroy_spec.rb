require 'rails_helper'

describe V2::Forum::PostsController do
  describe 'DELETE /forum/posts/:id', version: 2 do
    let(:record) { create(:post) }
    let(:record_url) { "/v2/forum/posts/#{record.id}" }
    let(:record_permission) { 'forum/post.destroy' }

    it_behaves_like 'a destroyable and permissible model'
  end
end
