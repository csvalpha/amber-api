require 'rails_helper'

RSpec.describe DeclarationPdf do
  subject(:pdf) { described_class.new(declaration) }

  let(:user) { create(:user, first_name: 'Jan', last_name_prefix: 'de', last_name: 'Vries') }
  let(:declaration) do
    create(:declaration, :approved, user:, amount: 12.5, description: 'Boodschappen borrel',
                                    purchase_date: Date.new(2026, 11, 1), created_at: Time.zone.local(2026, 11, 18, 12))
  end
  let(:text) { PDF::Inspector::Text.analyze(pdf.render).strings.join(' ') }
  let(:page_count) { PDF::Inspector::Page.analyze(pdf.render).pages.size }

  describe '#filename' do
    it { expect(pdf.filename).to eq "2026-11-18_jan_de-vries_#{declaration.id}_declaratie.pdf" }

    context 'when the user has no last name prefix' do
      let(:user) { create(:user, first_name: 'Anne Marie', last_name_prefix: nil, last_name: "D'Artagnan") }

      it { expect(pdf.filename).to eq "2026-11-18_anne-marie_d-artagnan_#{declaration.id}_declaratie.pdf" }
    end
  end

  describe '#folder' do
    it { expect(pdf.folder).to eq '2026-2027' }

    context 'when bought before August' do
      let(:declaration) { create(:declaration, :approved, user:, purchase_date: Date.new(2026, 7, 31)) }

      it { expect(pdf.folder).to eq '2025-2026' }
    end
  end

  describe '#render' do
    it { expect(pdf.render).to start_with '%PDF' }
    it { expect(page_count).to eq 1 }
    it { expect(text).to include 'Jan de Vries', '€ 12,50', 'Boodschappen borrel', '01-11-2026' }
    it { expect(text).to include 'Bon ontbreekt', declaration.missing_receipt_reason }
    it { expect(text).to include 'geen actief mandaat' }

    context 'when the user has a mandate' do
      let!(:mandate) { create(:mandate, user:) }

      it { expect(text).to include mandate.iban }

      context 'when without the IBAN' do
        subject(:pdf) { described_class.new(declaration, include_iban: false) }

        it { expect(text).not_to include mandate.iban, 'IBAN' }
        it { expect(text).to include 'Jan de Vries', '€ 12,50' }
      end
    end

    context 'when with an image receipt' do
      let(:declaration) { create(:declaration, :approved, :with_receipt) }

      it { expect(text).not_to include 'Bon ontbreekt' }
      it { expect(page_count).to eq 1 }
      it { expect(PDF::Inspector::XObject.analyze(pdf.render).page_xobjects.first).not_to be_empty }
    end

    context 'when with a pdf receipt' do
      let(:declaration) { create(:declaration, :approved, :with_pdf_receipt) }

      it { expect(page_count).to eq 1 }
      it { expect(PDF::Inspector::XObject.analyze(pdf.render).page_xobjects.first).not_to be_empty }
    end

    context 'when with a committee, remarks and paid by Alpha' do
      let(:group) { create(:group, name: 'Barcie', declarations_allowed: true) }
      let(:declaration) do
        create(:declaration, :approved, group:, remarks: 'Voor de borrel', paid_by_alpha: true)
      end

      it { expect(text).to include('Commissie', 'Barcie', 'Voor de borrel', 'Alpha (niets terug te betalen)') }
    end

    context 'when without the optional details' do
      it { expect(text).not_to include('Commissie', 'Opmerkingen', 'Betaald door') }
    end

    context 'when with a multi-page pdf receipt' do
      let(:declaration) { create(:declaration, :approved, :with_pdf_receipt) }

      let(:receipt_path) { Rails.root.join('spec', 'support', 'files', 'receipt_three_pages.pdf') }

      before do
        stub_const('PdfRasterizer::MAX_PAGES', 2)
        declaration.update!(receipt: Rack::Test::UploadedFile.new(receipt_path, 'application/pdf'))
      end

      it 'renders each page up to the maximum' do
        expect(page_count).to eq 2
      end

      it { expect(PDF::Inspector::XObject.analyze(pdf.render).page_xobjects.map(&:size)).to eq [1, 1] }
    end

    context 'when the reason for the missing receipt has the maximum length' do
      let(:reason) { "#{Array.new(42) { |i| "Regel #{i} van de uitleg" }.join("\n")}\nEINDE".first(1000) }
      let(:declaration) { create(:declaration, :approved, missing_receipt_reason: reason) }

      it { expect(reason.length).to be <= 1000 }
      it { expect(page_count).to eq 1 }
      it { expect(text).to include 'EINDE' }
    end

    context 'when the pdf receipt can not be rasterized' do
      let(:declaration) { create(:declaration, :approved, :with_pdf_receipt) }

      before { allow(PdfRasterizer).to receive(:pages).and_raise(PdfRasterizer::Error) }

      it { expect(text).to include 'Bon kon niet worden weergegeven' }
      it { expect(page_count).to eq 1 }
    end

    context 'when the description contains many line breaks' do
      let(:declaration) { create(:declaration, :approved, description: "a\n" * 120) }

      it { expect(text).to include 'Goedgekeurd op' }
      it { expect(page_count).to eq 1 }
    end

    context 'when the description contains characters outside of the font' do
      let(:declaration) { create(:declaration, :approved, description: 'Taart 🎂') }

      it { expect(text).to include 'Taart ?' }
    end
  end
end
