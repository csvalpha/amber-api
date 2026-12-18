require 'rails_helper'

RSpec.describe DeclarationPolicy, type: :policy do
  let(:owner) { create(:user) }
  let!(:own_declaration) { create(:declaration, user: owner) }
  let!(:other_declaration) { create(:declaration) }

  describe DeclarationPolicy::Scope do
    subject(:resolved) { described_class.new(user, Declaration.all).resolve }

    context 'when the user has read permission' do
      let(:user) { create(:user, user_permission_list: ['declaration.read']) }

      it { expect(resolved).to contain_exactly(own_declaration, other_declaration) }
    end

    context 'when the user is a member' do
      let(:user) { owner }

      it { expect(resolved).to contain_exactly(own_declaration) }
    end

    context 'when there is no user (e.g. an application token)' do
      let(:user) { Doorkeeper::Application.new }

      it { expect(resolved).to be_empty }
    end
  end

  describe '#book?' do
    let(:treasurer) { create(:user, user_permission_list: ['declaration.update']) }

    it { expect(described_class.new(treasurer, create(:declaration, :approved)).book?).to be true }
    it { expect(described_class.new(treasurer, create(:declaration, :approved, status: :paid)).book?).to be true }
    it { expect(described_class.new(treasurer, create(:declaration)).book?).to be false }
    it { expect(described_class.new(owner, create(:declaration, :approved, user: owner)).book?).to be false }
  end

  describe '#replace_group? and #remove_group?' do
    let(:pending) { create(:declaration, user: owner) }
    let(:reader) { create(:user, user_permission_list: ['declaration.read']) }

    it { expect(described_class.new(owner, pending).replace_group?(create(:group))).to be true }
    it { expect(described_class.new(owner, pending).remove_group?).to be true }
    it { expect(described_class.new(reader, pending).replace_group?(create(:group))).to be false }
    it { expect(described_class.new(reader, pending).remove_group?).to be false }

    it do
      approved = create(:declaration, :approved, user: owner)
      expect(described_class.new(owner, approved).replace_group?(create(:group))).to be false
    end
  end

  describe '#create_with_user?' do
    it { expect(described_class.new(owner, Declaration).create_with_user?(create(:user))).to be false }

    it do
      treasurer = create(:user, user_permission_list: ['declaration.update'])
      expect(described_class.new(treasurer, Declaration).create_with_user?(create(:user))).to be true
    end
  end
end
