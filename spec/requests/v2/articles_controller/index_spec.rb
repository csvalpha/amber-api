require 'rails_helper'

describe V2::ArticlesController do
  describe 'GET /articles', version: 2 do
    let(:records) do
      [
        create(:article, :public),
        create(:article)
      ]
    end
    let(:record_url) { '/v2/articles' }
    let(:record_permission) { 'article.read' }

    before { Bullet.enable = false }

    after { Bullet.enable = true }

    subject(:request) { get(record_url) }

    it_behaves_like 'an indexable model'
    it_behaves_like 'a searchable model', %i[title content]

    it_behaves_like 'a publicly visible index request' do
      let(:model_name) { :article }
    end

    describe 'sorting pinned articles first' do
      subject(:request) { get("#{record_url}?sort=-pinned,title") }

      include_context 'when authenticated'

      let(:pinned) { create(:article, :pinned, :public, title: 'Z') }

      before { records && pinned }

      it { expect(json_object_ids.first).to eq pinned.id }
    end
  end
end
