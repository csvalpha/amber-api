require 'rails_helper'

describe V2::Forum::PostsController do
  describe 'GET /forum/posts', version: 2 do
    let(:records) { create_list(:post, 3) }
    let(:record_url) { '/v2/forum/posts' }
    let(:record_permission) { 'forum/post.read' }
    let(:request) { get(record_url) }

    it_behaves_like 'a permissible model'
    it_behaves_like 'an indexable model'
    it_behaves_like 'a searchable model', %i[message]

    describe 'when authenticated' do
      include_context 'when authenticated' do
        let(:user) { create(:user, user_permission_list: [record_permission]) }
      end

      context 'when filtering on thread' do
        subject(:request) do
          get("#{record_url}?filter[thread_id]=#{records.first.thread_id},#{records.second.thread_id}")
        end

        it { expect(json_object_ids).to contain_exactly(records.first.id, records.second.id) }
      end
    end
  end
end
