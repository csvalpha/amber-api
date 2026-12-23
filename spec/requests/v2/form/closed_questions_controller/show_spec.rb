require 'rails_helper'

describe V2::Form::ClosedQuestionsController do
  describe 'GET /form/closed_questions/:id', version: 2 do
    # A record outside the policy scope is not found (v1: 403)
    it_behaves_like 'a permissible model', hidden_response: '404 Not Found' do
      let(:record) { create(:closed_question) }
      let(:record_url) { "/v2/form/closed_questions/#{record.id}" }
      let(:record_permission) { 'form/closed_question.read' }
    end
  end
end
