require 'rails_helper'

RSpec.describe TimestampFlag do
  # Article stores its pinned flag in pinned_at
  subject(:article) { build(:article, pinned_at: nil) }

  it { expect { article.pinned = 'true' }.to change(article, :pinned?).to(true) }
  it { expect { article.pinned = true }.to change(article, :pinned_at).from(nil) }

  context 'when already set' do
    subject(:article) { build(:article, pinned_at: 1.year.ago) }

    it { expect { article.pinned = true }.not_to change(article, :pinned_at) }
    it { expect { article.pinned = false }.to change(article, :pinned_at).to(nil) }
  end

  describe 'scope' do
    let!(:pinned) { create(:article, pinned: true) }

    before { create(:article, pinned: false) }

    it { expect(Article.pinned).to contain_exactly(pinned) }
  end
end
