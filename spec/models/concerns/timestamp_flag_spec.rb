require 'rails_helper'

RSpec.describe TimestampFlag do
  # Article stores its pinned flag in pinned_at
  subject(:article) { build(:article) }

  describe 'setting the flag' do
    it { expect(article.pinned).to be false }

    context 'when set to true' do
      before { article.pinned = true }

      it { expect(article.pinned?).to be true }
      it { expect(article.pinned_at).to be_within(1.minute).of(Time.zone.now) }
    end

    context 'when set to a string from the API' do
      before { article.pinned = 'true' }

      it { expect(article.pinned?).to be true }
    end

    context 'when set to true while already set' do
      subject(:article) { build(:article, pinned_at: 1.year.ago) }

      it { expect { article.pinned = true }.not_to(change(article, :pinned_at)) }
    end

    context 'when set to false and back to true before saving' do
      subject(:article) { create(:article, pinned_at: 1.year.ago) }

      before do
        article.pinned = false
        article.pinned = true
      end

      it { expect(article.pinned_changed?).to be false }
      it { expect(article.changed?).to be false }
    end

    context 'when set to false or nil' do
      subject(:article) { build(:article, pinned_at: 1.year.ago) }

      it { expect { article.pinned = false }.to change(article, :pinned_at).to(nil) }
      it { expect { article.pinned = nil }.to change(article, :pinned).to(false) }
    end
  end

  describe 'change tracking' do
    subject(:article) { create(:article) }

    it { expect { article.pinned = true }.to change(article, :pinned_changed?).to(true) }

    it do
      article.update!(pinned: true)
      expect(article.saved_change_to_pinned?).to be true
    end

    it do
      article.update!(pinned: false)
      expect(article.saved_change_to_pinned?).to be false
    end

    context 'when checking from and to' do
      before { article.update!(pinned: true) }

      it { expect { article.pinned = false }.to change { article.pinned_changed?(from: true, to: false) }.to(true) }
      it { expect { article.pinned = false }.not_to(change { article.pinned_changed?(from: false) }) }
      it { expect { article.pinned = true }.not_to(change(article, :pinned_changed?)) }
    end
  end

  describe 'scopes' do
    let!(:pinned) { create(:article, pinned: true) }
    let!(:unpinned) { create(:article, pinned: false) }

    it { expect(Article.pinned).to contain_exactly(pinned) }
    it { expect(Article.not_pinned).to contain_exactly(unpinned) }
    it { expect(Article.where_timestamp_flag(:pinned, ['true'])).to contain_exactly(pinned) }
    it { expect(Article.where_timestamp_flag(:pinned, 'false')).to contain_exactly(unpinned) }
    it { expect(Article.where_timestamp_flag(:pinned, %w[true false]).count).to eq 2 }
  end
end
