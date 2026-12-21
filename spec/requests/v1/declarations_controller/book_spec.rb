require 'rails_helper'

describe V1::DeclarationsController do
  describe 'POST /declarations/:id/book', version: 1 do
    let(:record) { create(:declaration, :approved) }
    let(:record_url) { "/v1/declarations/#{record.id}/book" }
    let(:booking_number) { ' 2026-0142 ' }
    let(:request) { post(record_url, booking_number:) }

    context 'when not authenticated' do
      it_behaves_like '401 Unauthorized'
    end

    context 'when authenticated as owner' do
      include_context 'when authenticated' do
        let(:user) { record.user }
      end

      it_behaves_like '403 Forbidden'
    end

    context 'when with permission' do
      include_context 'when authenticated' do
        let(:user) { create(:user, user_permission_list: ['declaration.update']) }
      end

      it_behaves_like '204 No Content'

      it { expect { request }.to(change { record.reload.booking_number }.to('2026-0142')) }
      it { expect { request }.to(change { record.reload.booked_by }.to(user)) }
      it { expect { request }.not_to(change { record.reload.status }) }

      context 'when the declaration is already paid' do
        let(:record) { create(:declaration, :approved, status: :paid) }

        it_behaves_like '204 No Content'

        it { expect { request }.to(change { record.reload.booked? }.to(true)) }
      end

      context 'when the declaration is pending' do
        let(:record) { create(:declaration) }

        it_behaves_like '403 Forbidden'
      end

      context 'when the declaration is rejected' do
        let(:record) { create(:declaration, :approved, status: :rejected, rejection_reason: 'Geen bon') }

        it_behaves_like '403 Forbidden'
      end

      context 'when without a booking number' do
        let(:booking_number) { ' ' }

        it_behaves_like '422 Unprocessable Content'

        it { expect { request }.not_to(change { record.reload.booked? }) }
      end
    end
  end
end
