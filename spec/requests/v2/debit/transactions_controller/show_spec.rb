require 'rails_helper'

describe V2::Debit::TransactionsController do
  describe 'GET /debit/transactions/:id', version: 2 do
    let(:record) { create(:transaction) }
    let(:record_url) { "/v2/debit/transactions/#{record.id}" }
    let(:record_permission) { 'debit/transaction.read' }

    it_behaves_like 'a permissible model', hidden_response: '404 Not Found'
  end
end
