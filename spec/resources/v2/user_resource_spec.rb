require 'rails_helper'

RSpec.describe V2::UserResource, type: :graphiti_resource do
  let(:record) { create(:user, user_details_sharing_preference: 'members_only') }
  let(:attributes) do
    params[:filter] = { id: record.id.to_s }
    JSON.parse(described_class.all(params).to_jsonapi)['data'].first['attributes'].keys
  end

  describe 'readable attributes' do
    context 'when reading someone else without permissions' do
      let(:current_user) { create(:user) }

      it { expect(attributes).to include('first_name', 'avatar_thumb_url') }
      it { expect(attributes).not_to include('email', 'login_enabled', 'ical_secret_key', 'password') }
    end

    context 'when reading someone else with read permission' do
      let(:current_user) { create(:user, user_permission_list: %w[user.read]) }

      it { expect(attributes).to include('email', 'address', 'picture_publication_preference') }
      it { expect(attributes).not_to include('login_enabled', 'ical_secret_key') }
    end

    context 'when reading themselves' do
      let(:current_user) { record }

      it { expect(attributes).to include('email', 'login_enabled', 'ical_secret_key', 'ical_categories') }
    end

    context 'when the Sofia application reads' do
      let(:current_application) { create(:application, scopes: 'sofia') }
      let(:record) { create(:user, allow_sofia_sharing: true) }

      it { expect(attributes).to include('email', 'birthday') }
      it { expect(attributes).not_to include('address', 'phone_number') }
    end
  end

  describe 'filter upcoming_birthdays' do
    # Outside the window, a random birthday would sometimes list the current user (who sees themselves)
    let(:current_user) { create(:user, birthday: 3.months.from_now - 20.years) }
    let!(:shared) { create(:user, birthday: 1.day.from_now - 20.years, user_details_sharing_preference: 'all_users') }

    before do
      create(:user, birthday: 1.day.from_now - 20.years, user_details_sharing_preference: 'hidden')
      params[:filter] = { upcoming_birthdays: true }
    end

    it 'only lists users whose details the current user may see' do
      expect(records).to contain_exactly(shared)
    end
  end
end
