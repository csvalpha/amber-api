require 'rails_helper'

describe V2::DeclarationsController do
  describe 'GET /declarations', version: 2 do
    let(:records) { create_list(:declaration, 3) }
    let(:record_url) { '/v2/declarations' }
    let(:record_permission) { 'declaration.read' }
    let(:request) { get(record_url) }

    it_behaves_like 'an indexable model'
    it_behaves_like 'a searchable model', %i[description]

    context 'when not authenticated' do
      it_behaves_like '401 Unauthorized'
    end

    context 'when authenticated as owner' do
      include_context 'when authenticated' do
        let(:user) { records.first.user }
      end

      it_behaves_like '200 OK'

      it { expect(json_object_ids).to contain_exactly(records.first.id) }
      it { expect(json['data'].first['attributes']).not_to have_key('receipt') }
      it { expect(json['data'].first['attributes']).to include('paid_amount', 'open_amount', 'has_receipt') }
      it { expect(json['data'].first['attributes']).not_to have_key('booking_number') }

      context 'when filtering on booked' do
        let(:request) { get("#{record_url}?filter[booked]=true") }

        before { records.first.update!(booking_number: '1', booked_at: Time.zone.now) }

        it 'does not filter, members do not see the booking' do
          expect(json_object_ids).to contain_exactly(records.first.id)
        end

        context 'when not booked' do
          let(:request) { get("#{record_url}?filter[booked]=false") }

          it { expect(json_object_ids).to contain_exactly(records.first.id) }
        end
      end

      context 'when searching on a booking number' do
        let(:request) { get("#{record_url}?filter[search]=BK-0142") }

        before { records.first.update!(booking_number: 'BK-0142', booked_at: Time.zone.now) }

        it 'does not find it, members do not see the booking' do
          expect(json_object_ids).to be_empty
        end
      end

      context 'when including the booker' do
        let(:request) { get("#{record_url}?include=booked_by") }

        before { records.first.update!(booking_number: '1', booked_at: Time.zone.now, booked_by: create(:user)) }

        it { expect(json['included'].to_a).to be_empty }
      end

      context 'when sorting on the booking number' do
        let(:request) { get("#{record_url}?sort=booking_number") }

        it_behaves_like '400 Bad Request'
      end
    end

    context 'when with permission' do
      include_context 'when authenticated' do
        let(:user) { create(:user, user_permission_list: [record_permission]) }
      end

      before { records }

      it_behaves_like '200 OK'

      it { expect(json_object_ids).to match_array(records.map(&:id)) }

      context 'when filtering on user' do
        subject(:request) { get("/v2/declarations?filter[user_id]=#{records.first.user_id}") }

        it { expect(json_object_ids).to contain_exactly(records.first.id) }
      end

      context 'when filtering on fiscal year' do
        let(:in_year) { create(:declaration, purchase_date: Date.new(2025, 9, 1)) }
        let(:request) { get("#{record_url}?filter[fiscal_year]=2025") }

        before do
          in_year
          create(:declaration, purchase_date: Date.new(2025, 7, 1))
        end

        it { expect(json_object_ids).to contain_exactly(in_year.id) }

        context 'when the year is not a number' do
          let(:request) { get("#{record_url}?filter[fiscal_year]=abc") }

          it_behaves_like '400 Bad Request'
        end
      end

      context 'when filtering on booked' do
        let(:booked) { create(:declaration, :approved, booking_number: '2026-0142', booked_at: Time.zone.now) }
        let(:request) { get("#{record_url}?filter[booked]=true") }

        before { booked }

        it { expect(json_object_ids).to contain_exactly(booked.id) }
        it { expect(json['data'].first['attributes']).to include('booking_number' => '2026-0142') }

        context 'when not booked' do
          let(:request) { get("#{record_url}?filter[booked]=false") }

          it { expect(json_object_ids).to match_array(records.map(&:id)) }
        end
      end

      context 'when searching on a booking number' do
        let(:booked) do
          create(:declaration, :approved, description: 'Taart', booking_number: 'BK-0142', booked_at: Time.zone.now)
        end
        let(:request) { get("#{record_url}?filter[search]=bk-0142") }

        before { booked }

        it { expect(json_object_ids).to contain_exactly(booked.id) }

        context 'when searching on a description' do
          let(:request) { get("#{record_url}?filter[search]=taart") }

          it { expect(json_object_ids).to contain_exactly(booked.id) }
        end
      end

      context 'when including the booker' do
        let(:booker) { create(:user) }
        let(:request) { get("#{record_url}?include=booked_by") }

        before { records.first.update!(booking_number: '1', booked_at: Time.zone.now, booked_by: booker) }

        it { expect(json['included'].pluck('id')).to contain_exactly(booker.id.to_s) }
      end

      context 'when filtering on status' do
        let(:approved) { create(:declaration, :approved) }
        let(:request) { get("#{record_url}?filter[status]=approved") }

        before { approved }

        it { expect(json_object_ids).to contain_exactly(approved.id) }
      end
    end
  end
end
