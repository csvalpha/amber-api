require 'rails_helper'

RSpec.describe V1::GroupResource, type: :resource do
  let(:user) { create(:user) }
  let(:context) { { user: } }
  let(:options) { { context: } }

  describe '#fetchable_fields' do
    let(:basic_fields) do
      %i[id name articles avatar_url avatar_thumb_url created_at updated_at mail_aliases
         memberships users permissions]
    end
    let(:authenticated_fields) do
      %i[description description_camofied kind recognized_at_gma rejected_at_gma administrative
         declarations_allowed]
    end
    let(:group) { create(:group) }
    let(:resource) { described_class.new(group, context) }

    context 'when unauthenticated' do
      let(:user) { nil }

      it { expect(resource.fetchable_fields).to match_array(basic_fields) }
    end

    context 'when authenticated' do
      let(:fields) { basic_fields + authenticated_fields }

      it { expect(resource.fetchable_fields).to match_array(fields) }
    end
  end

  describe 'filters' do
    let(:filtered) { described_class.apply_filters(Group, filter, options) }

    describe 'kind' do
      let(:filter) { { kind: ['bestuur'] } }
      let(:group) { create(:group, kind: 'bestuur') }
      let(:other_group) { create(:group, kind: 'commissie') }

      before do
        group
        other_group
      end

      it { expect(filtered).to eq [group] }
      it { expect(filtered.length).to eq 1 }
    end

    describe 'administrative' do
      let(:filter) { { administrative: [true] } }
      let(:group) { create(:group, administrative: true) }
      let(:other_group) { create(:group, administrative: false) }

      before do
        group
        other_group
      end

      it { expect(filtered).to eq [group] }
      it { expect(filtered.length).to eq 1 }
    end

    describe 'declarations_allowed' do
      let(:group) { create(:group, declarations_allowed: true) }
      let(:other_group) { create(:group, declarations_allowed: false) }

      before do
        group
        other_group
      end

      context 'when true' do
        let(:filter) { { declarations_allowed: [true] } }

        it { expect(filtered).to eq [group] }
      end

      context 'when false' do
        let(:filter) { { declarations_allowed: [false] } }

        it { expect(filtered).to eq [other_group] }
      end
    end
  end

  describe '#creatable_fields' do
    context 'when with update permission' do
      let(:user) { create(:user, user_permission_list: ['group.update']) }

      it { expect(described_class.creatable_fields(context)).to include(:declarations_allowed) }
    end

    context 'when without permission' do
      it { expect(described_class.creatable_fields(context)).not_to include(:declarations_allowed) }
    end
  end
end
