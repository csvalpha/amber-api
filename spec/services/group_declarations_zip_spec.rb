require 'rails_helper'

RSpec.describe GroupDeclarationsZip do
  subject(:zip) { described_class.fiscal_year(group, 2025) }

  let(:group) { create(:group, name: 'Barcie', declarations_allowed: true) }
  let(:jan) { create(:user, first_name: 'Jan', last_name_prefix: 'de', last_name: 'Vries') }
  let(:anne) { create(:user, first_name: 'Anne Marie', last_name_prefix: nil, last_name: 'Bakker') }
  let(:later) do
    create(:declaration, :approved, group:, user: jan, amount: 12.5, description: 'Taart',
                                    purchase_date: Date.new(2026, 3, 14))
  end
  let(:earlier) do
    create(:declaration, :approved, group:, user: anne, amount: -4, description: 'Statiegeld',
                                    purchase_date: Date.new(2025, 9, 1), status: :paid)
  end
  let(:entries) do
    Zip::InputStream.open(StringIO.new(zip.render)) do |io|
      result = {}
      while (entry = io.get_next_entry)
        result[entry.name] = io.read
      end
      result
    end
  end
  let(:overview) { CSV.parse(entries['overzicht.csv']) }

  before do
    later
    earlier
  end

  describe '#filename' do
    it { expect(zip.filename).to eq '2025-2026_barcie_declaraties.zip' }

    it do
      recent = described_class.recent(group, Date.new(2026, 12, 19))
      expect(recent.filename).to eq 'laatste-10-maanden_2026-12-19_barcie_declaraties.zip'
    end
  end

  describe '#declarations' do
    before do
      create(:declaration, group:, purchase_date: Date.new(2025, 10, 1))
      create(:declaration, :rejected, group:, purchase_date: Date.new(2025, 10, 1))
      create(:declaration, :approved, group:, purchase_date: Date.new(2025, 7, 31))
      create(:declaration, :approved, purchase_date: Date.new(2025, 10, 1))
    end

    it 'has the handled declarations of the group in the fiscal year, on purchase date' do
      expect(zip.declarations).to eq [earlier, later]
    end
  end

  describe '.recent' do
    it 'has the declarations of the last 10 months' do
      recent = described_class.recent(group, Date.new(2026, 12, 19))
      expect(recent.declarations).to eq [later]
    end
  end

  describe '#render' do
    it 'numbers the PDFs on purchase date with the date, first name, description and amount' do
      expect(entries.keys).to eq %w[001_2025-09-01_anne-marie_statiegeld_-4,00.pdf
                                    002_2026-03-14_jan_taart_12,50.pdf overzicht.csv]
    end

    it 'shortens a long description in the name' do
      later.description = 'Boodschappen voor de borrel van de barcie in december'
      expect(zip.entry_name(later, 1)).to eq '002_2026-03-14_jan_boodschappen-voor-de-borrel-van-de-barci_12,50.pdf'
    end

    it { expect(entries['002_2026-03-14_jan_taart_12,50.pdf']).to start_with '%PDF' }

    it 'lists the declarations in the overview' do
      expect(overview[1]).to eq ['1', '001_2025-09-01_anne-marie_statiegeld_-4,00.pdf', '2025-09-01', 'Anne Marie',
                                 'Bakker', 'Statiegeld', '-4,00', 'paid']
    end

    it { expect(overview.first).to eq described_class::OVERVIEW_HEADERS }
    it { expect(overview[2]).to include 'Jan', 'de Vries', '12,50' }
    it { expect(overview.last).to eq ['Totaal', nil, nil, nil, nil, nil, '8,50', nil] }

    it 'does not let a description run as a formula' do
      later.update_column(:description, '=1+1') # rubocop:disable Rails/SkipsModelValidations
      expect(overview[2]).to include "'=1+1"
    end

    context 'when the PDFs are stored on Nextcloud' do
      let(:base_url) { 'https://cloud.example.com/remote.php/dav/files/questor' }
      let(:stored_path) { DeclarationPdf.new(later).nextcloud_path }
      let!(:download) do
        stub_request(:get, "#{base_url}/#{stored_path}").to_return(status: 200, body: '%PDF stored')
      end

      before do
        allow(Rails.application.config.x).to receive_messages(nextcloud_url: 'https://cloud.example.com',
                                                              nextcloud_declarations_user: 'questor',
                                                              nextcloud_declarations_password: 'secret')
        later.update_column(:pdf_path, stored_path) # rubocop:disable Rails/SkipsModelValidations
      end

      it 'uses the stored PDF instead of rendering it again' do
        expect(entries['002_2026-03-14_jan_taart_12,50.pdf']).to eq '%PDF stored'
      end

      it 'downloads each stored PDF once' do
        entries
        expect(download).to have_been_requested.once
      end

      it 'renders a PDF that is not stored' do
        expect(entries['001_2025-09-01_anne-marie_statiegeld_-4,00.pdf']).to start_with '%PDF-'
      end

      context 'when it was stored in the old folder' do
        let(:old_path) { "Declaraties/2026/#{DeclarationPdf.new(later).filename}" }

        before { later.update_column(:pdf_path, old_path) } # rubocop:disable Rails/SkipsModelValidations

        it 'renders it again, the old upload still has the IBAN' do
          expect(entries['002_2026-03-14_jan_taart_12,50.pdf']).to start_with '%PDF-'
        end
      end

      context 'when it can not be downloaded' do
        before { stub_request(:get, "#{base_url}/#{stored_path}").to_return(status: 500) }

        it { expect(entries['002_2026-03-14_jan_taart_12,50.pdf']).to start_with '%PDF-' }
      end
    end

    context 'when there are no declarations' do
      subject(:zip) { described_class.fiscal_year(group, 2020) }

      it { expect(entries.keys).to eq %w[overzicht.csv] }
      it { expect(overview.last).to include 'Totaal', '0,00' }
    end
  end
end
