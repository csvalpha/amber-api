require 'rails_helper'

RSpec.describe AuthConstraint do
  describe '.sidekiq?' do
    def request_with_token(token)
      session = JSON.generate('authenticated' => { 'access_token' => token })
      Struct.new(:cookie_jar).new({ 'ember_simple_auth-session' => session })
    end

    # The test environment does not cache, the check must also be right with a real cache
    let(:cache) { ActiveSupport::Cache::MemoryStore.new }

    before { allow(Rails).to receive(:cache).and_return(cache) }

    context 'when not authenticated' do
      it { expect(described_class.sidekiq?(Struct.new(:cookie_jar).new({}))).to be false }
    end

    context 'with a session cookie that is not JSON' do
      let(:request) { Struct.new(:cookie_jar).new({ 'ember_simple_auth-session' => 'nonsense' }) }

      it { expect(described_class.sidekiq?(request)).to be false }
    end

    context 'when authenticated' do
      let(:user) { create(:user) }
      let(:access_token) { Doorkeeper::AccessToken.create!(resource_owner_id: user.id) }
      let(:request) { request_with_token(access_token.plaintext_token) }

      it { expect(described_class.sidekiq?(request)).to be false }

      context 'when authorized' do
        let(:user) { create(:user, sidekiq_access: true) }

        it { expect(described_class.sidekiq?(request)).to be true }

        it 'refuses a revoked token' do
          access_token.revoke
          expect(described_class.sidekiq?(request)).to be false
        end

        it 'refuses an expired token' do
          access_token.update!(expires_in: 1, created_at: 1.hour.ago)
          expect(described_class.sidekiq?(request)).to be false
        end
      end
    end

    context 'with a token that is the key of something else in the cache' do
      before { cache.write('another_entry', 'cached value') }

      it 'refuses it' do
        expect(described_class.sidekiq?(request_with_token('another_entry'))).to be false
      end
    end

    context 'with a token that does not exist' do
      it { expect(described_class.sidekiq?(request_with_token('unknown'))).to be false }
    end
  end
end
