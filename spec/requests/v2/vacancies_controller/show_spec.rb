require 'rails_helper'

describe V2::VacanciesController do
  describe 'GET /vacancies/:id', version: 2 do
    subject(:request) { get(record_url) }

    let(:record) { create(:vacancy) }
    let(:record_url) { "/v2/vacancies/#{record.id}" }
    let(:record_permission) { 'vacancy.read' }

    it_behaves_like 'a permissible model'
  end
end
