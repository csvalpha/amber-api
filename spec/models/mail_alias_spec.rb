require 'rails_helper'

RSpec.describe MailAlias do
  describe '#valid' do
    context 'when without moderation type' do
      subject(:mail_alias) { build_stubbed(:mail_alias, moderation_type: nil) }

      it { expect(mail_alias).not_to be_valid }
    end

    context 'when with group' do
      subject(:mail_alias) { build_stubbed(:mail_alias, :with_group) }

      it { expect(mail_alias).to be_valid }
    end

    context 'when with user' do
      subject(:mail_alias) { build_stubbed(:mail_alias, :with_user) }

      it { expect(mail_alias).to be_valid }
    end

    context 'when with unknown mail domain' do
      subject(:mail_alias) do
        build_stubbed(:mail_alias,
                      :with_group, email: 'blaat@example.org')
      end

      it { expect(mail_alias).not_to be_valid }
    end

    context 'when with duplicate email' do
      let(:other_mail_alias) { create(:mail_alias, :with_group) }

      subject(:mail_alias) do
        build(:mail_alias, :with_group, email: other_mail_alias.email)
      end

      it { expect(mail_alias).not_to be_valid }
    end

    context 'when without user and group' do
      subject(:mail_alias) { build_stubbed(:mail_alias, user: nil, group: nil) }

      it { expect(mail_alias).not_to be_valid }
    end

    context 'when with both user and group' do
      let(:user) { build_stubbed(:user) }

      subject(:mail_alias) do
        build_stubbed(:mail_alias, :with_group, user:)
      end

      before { mail_alias.valid? }

      it { expect(mail_alias.errors[:base].first).to include 'one group OR one user' }
    end

    context 'when with a moderated alias' do
      context 'when without moderator' do
        subject(:mail_alias) do
          build_stubbed(:mail_alias, :with_user, moderation_type: 'moderated')
        end

        before { mail_alias.valid? }

        it { expect(mail_alias.errors[:base].first).to include 'Must have a moderator' }
      end

      context 'when with moderator' do
        subject(:mail_alias) do
          build_stubbed(:mail_alias, :with_user, :with_moderator,
                        moderation_type: 'moderated')
        end

        it { expect(mail_alias).to be_valid }
      end
    end

    context 'when with a semi moderated alias' do
      subject(:mail_alias) do
        build_stubbed(:mail_alias, :with_user, moderation_type: 'semi_moderated')
      end

      before { mail_alias.valid? }

      it { expect(mail_alias.errors[:base].first).to include 'Must have a moderator' }
    end
  end

  describe '#mail_addresses' do
    context 'when with group' do
      subject(:mail_alias) { build_stubbed(:mail_alias, :with_group) }

      it do
        expect(mail_alias.mail_addresses).to match_array(mail_alias.group.users.map(&:email))
      end
    end

    context 'when with user' do
      subject(:mail_alias) { build_stubbed(:mail_alias, :with_user) }

      it { expect(mail_alias.mail_addresses).to contain_exactly(mail_alias.user.email) }
    end

    context 'when a recipient has subaddressing enabled' do
      subject(:mail_alias) do
        create(:mail_alias, :with_group, email: 'bestuur@test.csvalpha.nl')
      end

      let(:user) { create(:user, email: 'john@example.com', email_subaddressing_enabled: true) }
      let(:other_user) { create(:user, email: 'jane@example.com') }

      before do
        create(:membership, group: mail_alias.group, user:)
        create(:membership, group: mail_alias.group, user: other_user)
      end

      it do
        expect(mail_alias.mail_addresses).to include('john+bestuur@example.com', 'jane@example.com')
      end

      it { expect(mail_alias.mail_addresses).not_to include('john@example.com') }
    end
  end

  describe '#recipients' do
    context 'when with user' do
      subject(:mail_alias) { build_stubbed(:mail_alias, :with_user) }

      it { expect(mail_alias.recipients).to contain_exactly(mail_alias.user) }
    end

    context 'when with group' do
      subject(:mail_alias) { create(:mail_alias, :with_group) }

      let(:user) { create(:user) }

      before { create(:membership, group: mail_alias.group, user:) }

      it { expect(mail_alias.recipients).to include(user) }
    end
  end

  describe '#downcase_email' do
    subject(:mail_alias) do
      create(:mail_alias, :with_group, email: 'Test@test.csvalpha.nl')
    end

    it { expect(mail_alias.email).to eq 'test@test.csvalpha.nl' }
  end

  describe '#moderators' do
    context 'when with open alias' do
      context 'when without moderator' do
        subject(:mail_alias) do
          build_stubbed(:mail_alias, :with_group, moderation_type: 'open')
        end

        it { expect(mail_alias.mail_addresses).to be_empty }
      end

      context 'when with moderator' do
        subject(:mail_alias) do
          build_stubbed(:mail_alias, :with_user, :with_moderator,
                        moderation_type: 'open')
        end

        before { mail_alias.valid? }

        it {
          expect(mail_alias.errors[:base].first).to include 'Must have no moderator'
        }
      end
    end

    context 'when with moderated alias' do
      let(:moderator_group) { create(:group, users: [create(:user)]) }

      subject(:mail_alias) do
        build_stubbed(:mail_alias, :with_group,
                      moderation_type: 'moderated', moderator_group:)
      end

      it { expect(mail_alias.moderators.count).to be 1 }
    end
  end

  describe '#mail_addresses_str' do
    let(:mail_alias) { create(:mail_alias, :with_group) }
    let(:users) { create_list(:user, 2, groups: [mail_alias.group]) }

    before { users }

    it do
      expect(["#{users.first.email},#{users.second.email}",
              "#{users.second.email},#{users.first.email}"])
        .to include mail_alias.mail_addresses_str
    end
  end

  describe '#alias_name' do
    let(:mail_alias) { build(:mail_alias, email: 'test@test.csvalpha.nl') }

    it { expect(mail_alias.alias_name).to eq 'test' }
  end

  describe '#domain' do
    let(:mail_alias) { build(:mail_alias, email: 'test@test.csvalpha.nl') }

    it { expect(mail_alias.domain).to eq 'test.csvalpha.nl' }
  end

  describe '#moderated?' do
    context 'when open alias' do
      let(:mail_alias) { build(:mail_alias, moderation_type: 'open') }

      it { expect(mail_alias.moderated?).to be false }
    end

    context 'when moderated alias' do
      let(:mail_alias) { build(:mail_alias, moderation_type: 'moderated') }

      it { expect(mail_alias.moderated?).to be true }
    end
  end

  describe '#to_s' do
    context 'when with a user' do
      let(:user) do
        build_stubbed(:user, first_name: 'Alpha', last_name_prefix: nil,
                             last_name: 'Amber')
      end

      subject(:mail_alias) do
        build_stubbed(:mail_alias, user:, email: 'amber@test.csvalpha.nl')
      end

      it { expect(mail_alias.to_s).to eq('Alpha Amber <amber@test.csvalpha.nl>') }
    end

    context 'when with group' do
      let(:group) { create(:group, name: 'ICT-commissie') }

      subject(:mail_alias) do
        build_stubbed(:mail_alias, group:, user: nil,
                                   email: 'ict@test.csvalpha.nl')
      end

      it { expect(mail_alias.to_s).to eq('ICT-commissie <ict@test.csvalpha.nl>') }
    end
  end
end
