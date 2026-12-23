require 'rails_helper'

describe V2::ActivitiesController, :aggregate_failures, version: 2 do
  let(:record_permission) { 'activity.read' }

  describe 'GET /v2/activities' do
    subject(:request) { get(record_url) }

    let(:records) { create_list(:activity, 3, :with_form) }
    let(:record_url) { '/v2/activities' }

    it_behaves_like 'an indexable model'
    it_behaves_like 'a filterable model' do
      include_context 'when authenticated' do
        let(:user) { create(:user, user_permission_list: [record_permission]) }
      end
    end
    it_behaves_like 'a searchable model', %i[title description location]
    it_behaves_like 'a publicly visible index request' do
      let(:model_name) { :activity }
    end

    context 'when with permission' do
      include_context 'when authenticated' do
        let(:user) { create(:user, user_permission_list: [record_permission]) }
      end

      before { records }

      it 'returns the total count' do
        get('/v2/activities?stats[total]=count&page[size]=1')
        expect(last_json['meta']['stats']['total']['count']).to eq(3)
        expect(last_json['data'].size).to eq(1)
      end

      it 'sorts on the respond until of the form' do
        get('/v2/activities?sort=-form_respond_until')
        expect(last_ids).to eq(records.sort_by { |a| a.form.respond_until }.reverse.map(&:id))
      end

      it 'includes the group and only the requested fields' do
        user.user_permissions << Permission.find_or_create_by!(name: 'group.read')
        get('/v2/activities?include=group&fields[activities]=title')
        expect(last_json['data'].first['attributes'].keys).to eq(['title'])
        expect(last_json['included'].pluck('type').uniq).to eq(['groups'])
      end
    end

    describe 'filters' do
      include_context 'when authenticated' do
        let(:user) { create(:user, user_permission_list: [record_permission]) }
      end

      let!(:upcoming) { create(:activity, start_time: 1.day.from_now, end_time: 2.days.from_now) }
      let!(:passed) { create(:activity, start_time: 3.days.ago, end_time: 2.days.ago) }

      it 'filters upcoming activities' do
        get('/v2/activities?filter[upcoming]=true')
        expect(last_ids).to include(upcoming.id)
        expect(last_ids).not_to include(passed.id)
      end

      it 'filters on group' do
        get("/v2/activities?filter[group_id]=#{upcoming.group_id}")
        expect(last_ids).to contain_exactly(upcoming.id)
      end

      it 'filters closing activities' do
        closing = create(:activity, form: create(:form, respond_until: 1.day.from_now))
        get('/v2/activities?filter[closing]=true')
        expect(last_ids).to contain_exactly(closing.id)
      end
    end
  end

  describe 'GET /v2/activities/:id' do
    subject(:request) { get(record_url) }

    let(:record) { create(:activity) }
    let(:record_url) { "/v2/activities/#{record.id}" }
    let(:public_record) { create(:activity, :public) }
    let(:public_record_url) { "/v2/activities/#{public_record.id}" }

    it_behaves_like 'a publicly visible model', hidden_response: '404 Not Found'

    context 'when the activity does not exist' do
      let(:record_url) { '/v2/activities/0' }

      it_behaves_like '404 Not Found'
    end
  end

  describe 'POST /v2/activities' do
    let(:record) { create(:activity) }
    let(:record_url) { '/v2/activities' }
    let(:record_permission) { 'activity.create' }

    before { Bullet.enable = false }
    after { Bullet.enable = true }

    it_behaves_like 'a creatable model with group'

    it_behaves_like 'a creatable and permissible model' do
      # Without group_id: a group can only be set by its members (see 'a creatable model with group')
      let(:valid_attributes) { record.attributes.except('group_id') }
      let(:valid_relationships) { { author: { data: { id: record.author_id, type: 'users' } } } }
      let(:invalid_attributes) { { price: -35 } }
    end

    context 'when with permission' do
      include_context 'when authenticated' do
        let(:user) { create(:user, user_permission_list: [record_permission]) }
      end

      let(:another_user) { create(:user) }

      before do
        post(record_url, data: { type: 'activities',
                                 attributes: record.attributes.except('group_id')
                                                   .merge('description_camofied' => 'read only'),
                                 relationships: { author: { data: { id: another_user.id, type: 'users' } } } })
      end

      it 'sets the current user as author, whatever the payload says' do
        expect(Activity.last.author).to eq(user)
      end
    end
  end

  describe 'PUT /v2/activities/:id' do
    let(:record_permission) { 'activity.update' }
    let(:record) { create(:activity, :with_form) }
    let(:record_url) { "/v2/activities/#{record.id}" }

    it_behaves_like 'an updatable model with group' do
      before { Bullet.enable = false }

      after { Bullet.enable = true }
    end

    it_behaves_like 'an updatable and permissible model' do
      let(:invalid_attributes) { { price: -35 } }
    end

    context 'when with permission' do
      include_context 'when authenticated' do
        let(:user) { create(:user, user_permission_list: [record_permission]) }
      end

      subject(:request) do
        put(record_url, data: { id: record.id, type: 'activities',
                                relationships: { author: { data: { id: user.id, type: 'users' } } } })
      end

      it { expect { request && record.reload }.not_to(change(record, :author)) }
    end
  end

  describe 'DELETE /v2/activities/:id' do
    it_behaves_like 'a destroyable and permissible model' do
      let(:record) { create(:activity) }
      let(:record_url) { "/v2/activities/#{record.id}" }
      let(:record_permission) { 'activity.destroy' }
    end
  end
end
