require 'rails_helper'

describe V2::Debit::TransactionsController do
  describe 'DELETE /debit/transactions/:id', version: 2 do
    let(:record) { create(:transaction) }
    let(:record_url) { "/v2/debit/transactions/#{record.id}" }
    let(:record_permission) { 'debit/transaction.destroy' }

    it_behaves_like 'a destroyable and permissible model'
  end
end
