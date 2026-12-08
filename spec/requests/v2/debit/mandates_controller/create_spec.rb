require 'rails_helper'

describe V2::Debit::MandatesController do
  describe 'POST /debit/mandates', version: 2 do
    let(:record) { create(:mandate) }
    let(:record_url) { '/v2/debit/mandates' }
    let(:record_permission) { 'debit/mandate.create' }

    it_behaves_like 'a creatable and permissible model' do
      let(:invalid_attributes) { { start_date: '' } }
      let(:valid_relationships) do
        {
          user: { data: { id: record.user_id, type: 'users' } }
        }
      end
    end
  end
end
