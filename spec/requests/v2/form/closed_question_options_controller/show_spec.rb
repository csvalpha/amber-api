require 'rails_helper'

describe V2::Form::ClosedQuestionOptionsController do
  describe 'GET /form/closed_question_options/:id', version: 2 do
    it_behaves_like 'a permissible model' do
      let(:record) { create(:closed_question_option) }
      let(:record_url) { "/v2/form/closed_question_options/#{record.id}" }
      let(:record_permission) { 'form/closed_question_option.read' }
    end
  end
end
