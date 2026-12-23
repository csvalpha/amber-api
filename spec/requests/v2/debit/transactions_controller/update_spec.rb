require 'rails_helper'

describe V2::Debit::TransactionsController do
  describe 'PUT /debit/transactions/:id', version: 2 do
    let(:record) { create(:transaction) }
    let(:record_url) { "/v2/debit/transactions/#{record.id}" }
    let(:record_permission) { 'debit/transaction.update' }

    it_behaves_like 'an updatable and permissible model' do
      let(:invalid_attributes) { { description: '' } }
    end
  end
end
