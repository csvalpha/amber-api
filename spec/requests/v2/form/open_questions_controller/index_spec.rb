require 'rails_helper'

describe V2::Form::OpenQuestionsController do
  describe 'GET /form/open_questions', version: 2 do
    let(:records) { create_list(:open_question, 3) }
    let(:record_url) { '/v2/form/open_questions' }
    let(:record_permission) { 'form/open_question.read' }
    let(:request) { get(record_url) }

    it_behaves_like 'a permissible model'
    it_behaves_like 'an indexable model'
  end
end
