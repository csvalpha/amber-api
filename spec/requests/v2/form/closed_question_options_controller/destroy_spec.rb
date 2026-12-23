require 'rails_helper'

describe V2::Form::ClosedQuestionOptionsController do
  describe 'DELETE /form/closed_question_options/:id', version: 2 do
    it_behaves_like 'a destroyable and permissible model' do
      let(:record) { create(:closed_question_option) }
      let(:record_url) { "/v2/form/closed_question_options/#{record.id}" }
      let(:record_permission) { 'form/closed_question_option.destroy' }
    end
  end
end
