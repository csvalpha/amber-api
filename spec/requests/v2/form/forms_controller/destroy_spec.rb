require 'rails_helper'

describe V2::Form::FormsController do
  describe 'DELETE /form/forms/:id', version: 2 do
    let(:record) { create(:form) }
    let(:record_url) { "/v2/form/forms/#{record.id}" }
    let(:record_permission) { 'form/form.destroy' }

    it_behaves_like 'a destroyable and permissible model'
  end
end
