require 'rails_helper'

describe V2::Form::ClosedQuestionOptionsController do
  describe 'PUT /form/closed_question_options/:id', version: 2 do
    it_behaves_like 'an updatable and permissible model' do
      let(:record) { create(:closed_question_option) }
      let(:record_url) { "/v2/form/closed_question_options/#{record.id}" }
      let(:record_permission) { 'form/closed_question_option.update' }
      let(:valid_relationships) do
        {
          question: {
            data: { id: record.question_id, type: 'closed_questions' }
          }
        }
      end
      let(:invalid_relationships) do
        {
          question: {
            data: { id: nil, type: 'closed_questions' }
          }
        }
      end
    end
  end
end
