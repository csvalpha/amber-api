require 'rails_helper'

RSpec.describe V2::ArticleResource, type: :graphiti_resource do
  let(:record) { create(:article, author: current_user, group: nil) }

  # Like V2::ApplicationController#update
  def pin
    payload = { id: record.id, data: { id: record.id.to_s, type: 'articles', attributes: { pinned: true } } }
    Graphiti.with_context(GraphitiTestContext.new(current_user, nil), :update) do
      described_class.find(payload).update_attributes
    end
  end

  describe 'pinned' do
    context 'when the author pins their own article' do
      let(:current_user) { create(:user) }

      it 'is refused, only article managers may pin' do
        expect { pin }.to raise_error(Graphiti::Errors::InvalidRequest)
      end
    end

    context 'when an article manager pins' do
      let(:current_user) { create(:user, user_permission_list: %w[article.update]) }

      it { expect { pin }.to(change { record.reload.pinned }.to(true)) }
    end
  end
end
