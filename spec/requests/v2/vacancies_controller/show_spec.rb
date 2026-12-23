require 'rails_helper'

describe V2::VacanciesController do
  describe 'GET /vacancies/:id', version: 2 do
    subject(:request) { get(record_url) }

    let(:record) { create(:vacancy) }
    let(:record_url) { "/v2/vacancies/#{record.id}" }
    let(:record_permission) { 'vacancy.read' }

    # A record outside the policy scope is not found (v1: 403)
    it_behaves_like 'a permissible model', hidden_response: '404 Not Found'

    # Vacancies have no foreign key to groups, so the group can be gone (v1 falls back to the author)
    context 'when the group was deleted' do
      include_context 'when authenticated' do
        let(:user) { create(:user, user_permission_list: [record_permission]) }
      end

      before { record.group.destroy! }

      it { expect(request.status).to eq(200) }
      it { expect(json['data']['attributes']['author_name']).to eq(record.author.full_name) }
    end
  end
end
