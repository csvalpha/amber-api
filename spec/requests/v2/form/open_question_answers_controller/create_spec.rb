require 'rails_helper'

describe V2::Form::OpenQuestionAnswersController do
  describe 'POST /form/open_question_answers/:id', version: 2 do
    let(:record_url) { '/v2/form/open_question_answers' }
    let(:record_permission) { 'form/open_question_answer.create' }

    # An answer goes on your own response (the visitor without login has none)
    let(:responder) { defined?(user) ? user : create(:user) }

    it_behaves_like 'a creatable and permissible model' do
      let(:record) do
        build(:open_question_answer, question: create(:open_question)).tap do |answer|
          answer.response.update!(user: responder)
        end
      end
      let(:valid_relationships) do
        {
          response: { data: { id: record.response_id, type: 'responses' } },
          question: { data: { id: record.question_id, type: 'open_questions' } }
        }
      end
      let(:invalid_relationships) { { response: { data: { id: nil, type: 'responses' } } } }
    end

    it_behaves_like 'a re-creatable model' do
      let(:record) { create(:open_question_answer).tap { |answer| answer.response.update!(user:) } }
      let(:valid_relationships) do
        {
          response: { data: { id: record.response_id, type: 'responses' } },
          question: { data: { id: record.question_id, type: 'open_questions' } }
        }
      end

      before { record.destroy }
    end

    context 'when answering on the response of someone else' do
      include_context 'when authenticated' do
        let(:user) { create(:user, user_permission_list: [record_permission]) }
      end

      let(:question) { create(:open_question) }
      let(:other_response) { create(:response, form: question.form) }

      subject(:request) do
        post(record_url, data: { type: 'open_question_answers', attributes: { answer: 'Mine now' },
                                 relationships: { response: { data: { id: other_response.id, type: 'responses' } },
                                                  question: { data: { id: question.id, type: 'open_questions' } } } })
      end

      it_behaves_like '403 Forbidden'

      it { expect { request }.not_to(change(Form::OpenQuestionAnswer, :count)) }

      context 'when restoring a deleted answer of that response' do
        before { create(:open_question_answer, question:, response: other_response).destroy }

        it_behaves_like '403 Forbidden'

        it { expect { request }.not_to(change(Form::OpenQuestionAnswer, :count)) }
      end

      context 'when with permission to update all answers' do
        include_context 'when authenticated' do
          let(:user) { create(:user, user_permission_list: [record_permission, 'form/open_question_answer.update']) }
        end

        it_behaves_like '201 Created'
      end
    end
  end
end
