require 'rails_helper'

describe V2::Form::OpenQuestionsController do
  describe 'GET /form/open_questions/:id', version: 2 do
    it_behaves_like 'a permissible model' do
      let(:record) { create(:open_question) }
      let(:record_url) { "/v2/form/open_questions/#{record.id}" }
      let(:record_permission) { 'form/open_question.read' }
    end
  end
end
