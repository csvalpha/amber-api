require 'rails_helper'

describe V2::Form::OpenQuestionAnswersController do
  describe 'GET /form/open_question_answers/:id', version: 2 do
    # A record outside the policy scope is not found (v1: 403)
    it_behaves_like 'a permissible model', hidden_response: '404 Not Found' do
      let(:record) { create(:open_question_answer) }
      let(:record_url) { "/v2/form/open_question_answers/#{record.id}" }
      let(:record_permission) { 'form/open_question_answer.read' }
    end
  end
end
