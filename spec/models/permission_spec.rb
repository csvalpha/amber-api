require 'rails_helper'

RSpec.describe Permission do
  subject(:permission) { build_stubbed(:permission) }

  describe '#valid?' do
    it { expect(permission).to be_valid }

    context 'when without a name' do
      subject(:permission) { build_stubbed(:permission, name: nil) }

      it { expect(permission).not_to be_valid }
    end
  end

  describe '#really_destroy!' do
    subject(:permission) { create(:permission) }

    let(:groups_permission) { create(:groups_permissions, permission:) }
    let(:permissions_user) { PermissionsUsers.create!(user: create(:user), permission:) }

    before do
      groups_permission
      permissions_user
      permission.destroy
      permission.really_destroy!
    end

    it { expect(described_class.with_deleted.exists?(permission.id)).to be false }
    it { expect(GroupsPermissions.with_deleted.exists?(groups_permission.id)).to be false }
    it { expect(PermissionsUsers.with_deleted.exists?(permissions_user.id)).to be false }
  end
end
