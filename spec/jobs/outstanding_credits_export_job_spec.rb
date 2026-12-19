require 'rails_helper'

RSpec.describe OutstandingCreditsExportJob do
  let(:collection) { create(:collection, date: Date.new(2026, 12, 20)) }
  let(:filename) { OutstandingCreditsExport.new(collection).filename }
  let(:base_url) { 'https://cloud.example.com/remote.php/dav/files/questor' }
  let(:configured) { true }

  before do
    allow(Rails.application.config.x).to receive_messages(nextcloud_url: 'https://cloud.example.com',
                                                          nextcloud_declarations_user: 'questor',
                                                          nextcloud_declarations_password: 'secret')
    allow(NextcloudWebdav).to receive(:configured?).and_return(configured)
    stub_request(:mkcol, /#{base_url}/o).to_return(status: 201)
    stub_request(:put, /#{base_url}/o).to_return(status: 201)
  end

  describe '#perform' do
    before { described_class.perform_now(collection) }

    it do
      expect(a_request(:put, "#{base_url}/Openstaande%20tegoeden/2026-2027/#{filename}")).to have_been_made
    end

    context 'when Nextcloud is not configured' do
      let(:configured) { false }

      it { expect(a_request(:put, /#{base_url}/o)).not_to have_been_made }
    end
  end
end
