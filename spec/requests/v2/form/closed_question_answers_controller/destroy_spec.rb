require 'rails_helper'

describe V2::Form::ClosedQuestionAnswersController do
  describe 'DELETE /form/closed_question_answers/:id', version: 2 do
    it_behaves_like 'a destroyable and permissible model' do
      let(:record) { create(:closed_question_answer) }
      let(:record_url) { "/v2/form/closed_question_answers/#{record.id}" }
      let(:record_permission) { 'form/closed_question_answer.destroy' }
    end
  end
end
