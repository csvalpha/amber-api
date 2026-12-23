require 'rails_helper'

describe V2::VacanciesController do
  describe 'DELETE /vacancies/:id', version: 2 do
    let(:record) { create(:vacancy) }
    let(:record_url) { "/v2/vacancies/#{record.id}" }
    let(:record_permission) { 'vacancy.destroy' }

    it_behaves_like 'a destroyable and permissible model'
  end
end
