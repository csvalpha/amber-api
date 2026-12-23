require 'rails_helper'

# How v2 handles a write payload as amber-ui (ember-data) sends it, see V2::PayloadNormalization
describe V2::ApplicationController, :aggregate_failures, version: 2 do
  include_context 'when authenticated' do
    let(:user) { create(:user, user_permission_list: permissions) }
  end

  let(:permissions) { %w[activity.create activity.read] }
  let(:group) { create(:group, users: [user]) }
  let(:activity_attributes) { attributes_for(:activity).except(:cover_photo) }

  def create_activity(attributes: activity_attributes, relationships: {}, id: nil)
    post('/v2/activities', data: { id:, type: 'activities', attributes:, relationships: }.compact)
  end

  describe 'relationships' do
    it 'turns linkage into the foreign key' do
      create_activity(relationships: { group: { data: { type: 'groups', id: group.id } } })
      expect(Activity.last.group).to eq(group)
    end

    it 'clears the foreign key for empty linkage' do
      create_activity(relationships: { group: { data: nil } })
      expect(Activity.last.group).to be_nil
    end

    it 'ignores a relationship that can not be written' do
      create_activity(relationships: { author: { data: { type: 'users', id: create(:user).id } } })
      expect(Activity.last.author).to eq(user)
    end

    it 'ignores a foreign key sent as attribute' do
      create_activity(attributes: activity_attributes.merge(group_id: group.id))
      expect(Activity.last.group).to be_nil
    end
  end

  describe 'attributes' do
    it 'ignores read only attributes' do
      create_activity(attributes: activity_attributes.merge(description_camofied: 'x', created_at: 1.year.ago))
      expect(last_response).to have_http_status(:created)
    end

    it 'ignores an id' do
      create_activity(id: 123_456)
      expect(Activity.last.id).not_to eq(123_456)
    end

    it 'reports a value of the wrong type like a validation error' do
      create_activity(attributes: activity_attributes.merge(start_time: 'not a time'))
      expect(last_response).to have_http_status(:unprocessable_entity)
      expect(last_json['errors'].first['source']['pointer']).to eq('/data/attributes/start_time')
    end
  end

  describe 'to-many relationships' do
    let(:record) { create(:group, users: [user]) }
    let(:permission) { create(:permission, name: 'poll.destroy') }

    subject(:request) do
      put("/v2/groups/#{record.id}", data: {
            id: record.id, type: 'groups',
            relationships: { permissions: { data: [{ type: 'permissions', id: permission.id }] } }
          })
    end

    context 'when managing groups' do
      let(:permissions) { %w[group.update] }

      it 'replaces the related records' do
        record.permissions << create(:permission, name: 'vacancy.destroy')
        request
        expect(record.reload.permissions).to contain_exactly(permission)
      end
    end

    context 'when only a member of the group' do
      let(:permissions) { [] }

      it 'ignores them' do
        request
        expect(record.reload.permissions).to be_empty
      end
    end
  end

  describe 'sideposting' do
    let(:permissions) do
      %w[form/form.create form/open_question.create form/closed_question.create form/closed_question_option.create]
    end

    let(:request) do
      post('/v2/form/forms', data: {
             type: 'forms',
             attributes: { respond_from: 1.day.ago, respond_until: 1.week.from_now },
             relationships: {
               open_questions: { data: [{ type: 'open_questions', 'temp-id': 'open', method: 'create' }] },
               closed_questions: { data: [{ type: 'closed_questions', 'temp-id': 'closed', method: 'create' }] }
             }
           }, included: [
             { type: 'open_questions', 'temp-id': 'open',
               attributes: { question: 'Name?', field_type: 'text', required: true, position: 0 } },
             { type: 'closed_questions', 'temp-id': 'closed',
               attributes: { question: 'Coming?', field_type: 'radio', required: true, position: 1 },
               relationships: { options: { data: [{ type: 'closed_question_options', 'temp-id': 'yes',
                                                    method: 'create' }] } } },
             { type: 'closed_question_options', 'temp-id': 'yes', attributes: { option: 'Yes', position: 0 } }
           ])
    end

    it 'creates a form with its questions and options in one request' do
      request
      expect(last_response).to have_http_status(:created)
      form = Form::Form.last
      expect(form.open_questions.pluck(:question)).to eq(['Name?'])
      expect(form.closed_questions.first.options.pluck(:option)).to eq(['Yes'])
    end

    context 'without permission for one of the records' do
      let(:permissions) { %w[form/form.create form/open_question.create form/closed_question.create] }

      it 'creates nothing' do
        expect { request }.not_to change(Form::Form, :count)
        expect(last_response).to have_http_status(:forbidden)
      end
    end
  end
end
