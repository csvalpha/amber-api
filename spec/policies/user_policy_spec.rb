require 'rails_helper'

RSpec.describe UserPolicy, type: :policy do
  subject(:policy) { described_class }

  let(:user) { build_stubbed(:user) }

  describe UserPolicy::Scope do
    subject(:resolved) { described_class.new(user_or_application, User.all).resolve }

    let!(:sharing_user) { create(:user, allow_sofia_sharing: true) }
    let!(:other_user) { create(:user, allow_sofia_sharing: false) }

    context 'when there is a user' do
      let(:user_or_application) { user }

      it { expect(resolved).to include(sharing_user, other_user) }
    end

    context 'when the application is Sofia' do
      let(:user_or_application) { Doorkeeper::Application.new(scopes: 'sofia') }

      it { expect(resolved).to contain_exactly(sharing_user) }
    end

    context 'when it is another application' do
      let(:user_or_application) { Doorkeeper::Application.new }

      it { expect(resolved).to be_empty }
    end

    context 'when not logged in' do
      let(:user_or_application) { nil }

      it { expect(resolved).to be_empty }
    end
  end

  permissions :index? do
    describe 'when authenticated' do
      it { expect(policy).to permit(user, create(:user)) }
    end
  end

  permissions :show? do
    describe 'when authenticated' do
      it { expect(policy).to permit(user, create(:user)) }
    end

    describe 'when with sofia application' do
      let(:application) { Doorkeeper::Application.create(name: 'Sofia', scopes: 'sofia') }

      it do
        expect(policy).to permit(application,
                                 create(:user, allow_sofia_sharing: true))
      end

      it do
        expect(policy).not_to permit(application,
                                     create(:user, allow_sofia_sharing: false))
      end
    end
  end

  permissions :update? do
    let(:record_permission) { 'user.update' }

    describe 'when user is not itself' do
      it { expect(policy).not_to permit(user, build_stubbed(:user)) }
    end

    describe 'when user is itself' do
      it { expect(policy).to permit(user, user) }
    end

    describe 'when with permission' do
      let(:permitted_user) { create(:user, user_permission_list: [record_permission]) }

      it { expect(policy).to permit(permitted_user, user) }
    end
  end
end
