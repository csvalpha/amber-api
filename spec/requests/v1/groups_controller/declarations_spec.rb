require 'rails_helper'

describe V1::GroupsController do
  describe 'GET /groups/:id/declarations', version: 1 do
    let(:record) { create(:group, name: 'Barcie', declarations_allowed: true) }
    let(:record_url) { "/v1/groups/#{record.id}/declarations?fiscal_year=2025" }
    let(:request) { get(record_url) }

    before do
      Timecop.freeze(Date.new(2026, 12, 19))
      create(:declaration, :approved, group: record, purchase_date: Date.new(2025, 9, 1))
    end

    after { Timecop.return }

    context 'when not authenticated' do
      it_behaves_like '401 Unauthorized'
    end

    context 'when authenticated' do
      include_context 'when authenticated'

      it_behaves_like '403 Forbidden'

      context 'when a member of the group' do
        before { create(:membership, user:, group: record) }

        it_behaves_like '200 OK'

        it { expect(request.headers['Content-Type']).to eq 'application/zip' }
        it { expect(request.headers['Content-Disposition']).to include '2025-2026_barcie_declaraties.zip' }
        it { expect(request.body).to start_with 'PK' }

        context 'when the fiscal year is not a number' do
          let(:record_url) { "/v1/groups/#{record.id}/declarations?fiscal_year=abc" }

          it_behaves_like '422 Unprocessable Content in Plain Text'
        end

        context 'when the fiscal year ended more than 10 months ago' do
          let(:record_url) { "/v1/groups/#{record.id}/declarations?fiscal_year=2024" }

          it_behaves_like '403 Forbidden'
        end
      end
    end

    context 'when with permission' do
      include_context 'when authenticated' do
        let(:user) { create(:user, user_permission_list: ['declaration.read']) }
      end

      it_behaves_like '200 OK'

      context 'when the fiscal year is older' do
        let(:record_url) { "/v1/groups/#{record.id}/declarations?fiscal_year=2020" }

        it_behaves_like '200 OK'
      end
    end
  end
end
