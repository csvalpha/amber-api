require 'rails_helper'

describe V2::Form::ClosedQuestionOptionsController do
  describe 'GET /form/closed_question_options', version: 2 do
    let(:records) { create_list(:closed_question_option, 3) }
    let(:record_url) { '/v2/form/closed_question_options' }
    let(:record_permission) { 'form/closed_question_option.read' }
    let(:request) { get(record_url) }

    it_behaves_like 'a permissible model'
    it_behaves_like 'an indexable model'
  end
end
