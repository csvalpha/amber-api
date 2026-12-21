require 'rails_helper'

describe V2::DeclarationsController do
  describe 'POST /declarations', version: 2 do
    let(:record_url) { '/v2/declarations' }
    let(:white_pixel) { 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+ip1sAAAAASUVORK5CYII=' }
    let(:attributes) do
      { amount: 12.5, description: 'Boodschappen borrel', purchase_date: Date.yesterday,
        receipt: "data:image/png;base64,#{white_pixel}" }
    end
    let(:request) { post(record_url, data: { type: 'declarations', attributes: }) }

    context 'when not authenticated' do
      it_behaves_like '401 Unauthorized'

      it { expect { request }.not_to(change(Declaration, :count)) }
    end

    context 'when authenticated' do
      include_context 'when authenticated'

      it_behaves_like '201 Created'

      it { expect { request }.to(change(Declaration, :count).by(1)) }

      it 'creates the declaration for the current user' do
        request
        expect(Declaration.last.user).to eq user
      end

      it 'stores the receipt outside of public' do
        request
        expect(Declaration.last.receipt.path).not_to include(Rails.public_path.to_s)
      end

      it { expect(request && Declaration.last).to be_pending }

      context 'when without receipt but with a reason' do
        let(:attributes) do
          { amount: 12.5, description: 'Boodschappen', purchase_date: Date.yesterday,
            missing_receipt_reason: 'Bon kwijtgeraakt' }
        end

        it_behaves_like '201 Created'
      end

      context 'when without receipt and without a reason' do
        let(:attributes) { { amount: 12.5, description: 'Boodschappen', purchase_date: Date.yesterday } }

        it_behaves_like '422 Unprocessable Content'
      end

      context 'when trying to set the status' do
        let(:attributes) { super().merge(status: 'approved') }

        it { expect(request && Declaration.last).to be_pending }
      end

      context 'when with a committee, remarks and paid by Alpha' do
        let(:group) { create(:group, declarations_allowed: true) }
        let(:attributes) { super().merge(remarks: 'Voor de borrel', paid_by_alpha: true) }
        let(:request) do
          post(record_url, data: { type: 'declarations', attributes:,
                                   relationships: { group: { data: { id: group.id, type: 'groups' } } } })
        end

        it_behaves_like '201 Created'

        it do
          expect(request && Declaration.last).to have_attributes(group:, remarks: 'Voor de borrel',
                                                                 paid_by_alpha?: true)
        end
      end

      context 'when with a committee that does not allow declarations' do
        let(:group) { create(:group, declarations_allowed: false) }
        let(:request) do
          post(record_url, data: { type: 'declarations', attributes:,
                                   relationships: { group: { data: { id: group.id, type: 'groups' } } } })
        end

        it_behaves_like '422 Unprocessable Content'
      end

      context 'when declaring for another member' do
        let(:member) { create(:user) }
        let(:request) do
          post(record_url, data: { type: 'declarations', attributes:,
                                   relationships: { user: { data: { id: member.id, type: 'users' } } } })
        end

        it 'ignores the member for a member without permission' do
          request
          expect(Declaration.last.user).to eq user
        end

        context 'when the treasurer' do
          let(:user) { create(:user, user_permission_list: ['declaration.update']) }

          it_behaves_like '201 Created'

          it { expect(request && Declaration.last.user).to eq member }
        end
      end
    end
  end
end
