require 'rails_helper'

describe V2::Form::ResponsesController do
  describe 'DELETE /form/responses/:id', version: 2 do
    let(:form) { create(:form) }

    let(:record) { create(:response, form:) }
    let(:record_url) { "/v2/form/responses/#{record.id}" }
    let(:record_permission) { 'form/response.destroy' }

    let(:open_question) { create(:open_question, form:) }
    let(:closed_question) { create(:closed_question, form:) }
    let(:closed_question_option) do
      create(:closed_question_option, question: closed_question)
    end

    before do
      open_question
      closed_question
      closed_question_option
    end

    it_behaves_like 'a destroyable and permissible model'

    context 'when destroy without permission' do
      subject(:request) { delete(record_url) }

      include_context 'when authenticated' do
        let(:user) { create(:user, user_permission_list: []) }
      end

      let(:record) { create(:response, form:, user:) }

      it_behaves_like '204 No Content'

      it { expect { request }.to(change { record.class.count }.by(-1)) }

      context 'when destroy someone elses record' do
        let(:another_user) { create(:user, user_permission_list: []) }
        let(:record) { create(:response, form:, user: another_user) }

        it_behaves_like '403 Forbidden'
      end

      context 'when the form is closed' do
        before do
          record
          form.update_columns(respond_from: 2.weeks.ago, respond_until: 1.day.ago) # rubocop:disable Rails/SkipsModelValidations
        end

        it_behaves_like '422 Unprocessable Content'

        it { expect { request }.not_to(change { record.class.count }) }
      end
    end
  end
end
