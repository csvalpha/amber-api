require 'rails_helper'

describe V2::AlumniContributionsController, version: 2 do
  include_context 'when authenticated' do
    let(:user) { create(:user, user_permission_list: %w[alumni_contribution.create]) }
  end

  let(:attributes) { { sponsoring_amount: 10, help_digtus: true, help_kring: false, help_vereniging: false } }

  describe 'POST /v2/alumni_contributions' do
    context 'without a user' do
      before { post('/v2/alumni_contributions', data: { type: 'alumni_contributions', attributes: }) }

      it { expect(AlumniContribution.last.user).to eq(user) }
    end

    context 'with another user' do
      let(:other_user) { create(:user) }

      before do
        post('/v2/alumni_contributions', data: {
               type: 'alumni_contributions', attributes:,
               relationships: { user: { data: { type: 'users', id: other_user.id } } }
             })
      end

      it { expect(AlumniContribution.last.user).to eq(other_user) }
    end
  end

  describe 'PUT /v2/alumni_contributions/:id' do
    let(:record) { create(:alumni_contribution, user:) }

    before do
      put("/v2/alumni_contributions/#{record.id}", data: {
            id: record.id, type: 'alumni_contributions',
            relationships: { user: { data: { type: 'users', id: create(:user).id } } }
          })
    end

    it 'can not move the contribution to another user' do
      expect(record.reload.user).to eq(user)
    end
  end
end
