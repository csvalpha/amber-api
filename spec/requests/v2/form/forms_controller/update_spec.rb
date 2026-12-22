require 'rails_helper'

describe V2::Form::FormsController do
  describe 'PUT /form/forms/:id', version: 2 do
    let(:record) { create(:form, :with_author) }
    let(:record_url) { "/v2/form/forms/#{record.id}" }
    let(:record_permission) { 'form/form.update' }

    it_behaves_like 'an updatable and permissible model' do
      let(:invalid_attributes) { { respond_from: '' } }
    end

    context 'when with permission' do
      include_context 'when authenticated' do
        let(:user) { create(:user, user_permission_list: [record_permission]) }
      end

      subject(:request) { put(record_url) }

      it { expect { request && record.reload }.not_to(change(record, :author)) }
    end

    context 'when user is author' do
      include_context 'when authenticated' do
        let(:user) { record.author }
      end

      subject(:request) do
        put(record_url,
            data: {
              id: record.id,
              type: record_type(record)
            })
      end

      it_behaves_like '200 OK'
    end

    # The author owns the form after leaving its group (Form::Form#owners): only a new group is checked
    context 'when the author is not in the group of the form' do
      include_context 'when authenticated' do
        let(:user) { record.author }
      end

      let(:record) { create(:form, :with_author, group: create(:group)) }

      context 'when only changing the form' do
        subject(:request) do
          put(record_url, data: { id: record.id, type: record_type(record),
                                  attributes: { respond_until: 2.weeks.from_now.iso8601 } })
        end

        it_behaves_like '200 OK'
      end

      context 'when moving the form to another group' do
        subject(:request) do
          put(record_url, data: { id: record.id, type: record_type(record),
                                  relationships: { group: { data: { id: create(:group).id, type: 'groups' } } } })
        end

        it_behaves_like '422 Unprocessable Content'
      end
    end
  end
end
