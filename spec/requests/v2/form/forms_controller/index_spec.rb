require 'rails_helper'

describe V2::Form::FormsController do
  describe 'GET /form/forms', version: 2 do
    let(:records) { create_list(:form, 3) }
    let(:record_url) { '/v2/form/forms' }
    let(:record_permission) { 'form/form.read' }
    let(:request) { get(record_url) }

    it_behaves_like 'a permissible model'
    it_behaves_like 'an indexable model'
  end
end
