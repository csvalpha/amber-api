require 'rails_helper'

RSpec.describe NextcloudWebdav do
  subject(:client) { described_class.new(url: 'https://cloud.example.com/', user: 'questor', password: 'secret') }

  let(:base_url) { 'https://cloud.example.com/remote.php/dav/files/questor' }

  describe '#upload' do
    let!(:mkcol_root) { stub_request(:mkcol, "#{base_url}/Declaraties").to_return(status: 405) }
    let!(:mkcol_year) { stub_request(:mkcol, "#{base_url}/Declaraties/2026").to_return(status: 201) }
    let!(:put) do
      stub_request(:put, "#{base_url}/Declaraties/2026/bon%20%231.pdf")
        .with(body: 'pdf', basic_auth: %w[questor secret]).to_return(status: 201)
    end

    before { client.upload('Declaraties/2026/bon #1.pdf', 'pdf') }

    it { expect(mkcol_root).to have_been_requested }
    it { expect(mkcol_year).to have_been_requested }
    it { expect(put).to have_been_requested }

    context 'when the upload fails' do
      before { stub_request(:put, "#{base_url}/Declaraties/2026/bon.pdf").to_return(status: 507) }

      it { expect { client.upload('Declaraties/2026/bon.pdf', 'pdf') }.to raise_error(NextcloudWebdav::Error) }
    end
  end

  describe '#download' do
    it 'returns the content of the file' do
      stub_request(:get, "#{base_url}/Declaraties/bon.pdf").with(basic_auth: %w[questor secret])
                                                           .to_return(status: 200, body: '%PDF stored')
      expect(client.download('Declaraties/bon.pdf')).to eq '%PDF stored'
    end

    it 'raises when the file can not be fetched' do
      stub_request(:get, "#{base_url}/Declaraties/bon.pdf").to_return(status: 404)
      expect { client.download('Declaraties/bon.pdf') }.to raise_error(NextcloudWebdav::Error)
    end
  end

  describe '#delete' do
    it 'ignores files that are already gone' do
      stub_request(:delete, "#{base_url}/old.pdf").to_return(status: 404)
      expect { client.delete('old.pdf') }.not_to raise_error
    end
  end

  describe '.new' do
    it 'refuses to send credentials over plain http' do
      expect { described_class.new(url: 'http://cloud.example.com', user: 'questor', password: 'secret') }
        .to raise_error(ArgumentError, /https/)
    end
  end

  describe '.configured?' do
    context 'when not configured' do
      before do
        allow(Rails.application.config.x).to receive_messages(nextcloud_url: nil,
                                                              nextcloud_declarations_user: nil,
                                                              nextcloud_declarations_password: nil)
      end

      it { expect(described_class.configured?).to be false }
    end

    context 'when configured' do
      before do
        allow(Rails.application.config.x).to receive_messages(nextcloud_url: 'https://cloud.example.com',
                                                              nextcloud_declarations_user: 'questor',
                                                              nextcloud_declarations_password: 'secret')
      end

      it { expect(described_class.configured?).to be true }
      it { expect(described_class.from_config).to be_a described_class }
    end
  end
end
