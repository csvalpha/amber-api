require 'rails_helper'

RSpec.describe PdfRasterizer do
  let(:files) { Rails.root.join('spec', 'support', 'files') }
  let(:pdf_path) { files.join('receipt.pdf').to_s }

  describe '.pages' do
    it 'renders a jpg bounded to A4 at 150 dpi' do
      image = described_class.pages(pdf_path) { |paths| MiniMagick::Image.open(paths.first) }
      expect([image.type, image.width <= 1241, image.height <= 1755]).to eq ['JPEG', true, true]
    end

    it 'renders every page' do
      expect(described_class.pages(files.join('receipt_three_pages.pdf').to_s, &:size)).to eq 3
    end

    it 'renders at most MAX_PAGES pages' do
      stub_const('PdfRasterizer::MAX_PAGES', 2)
      expect(described_class.pages(files.join('receipt_three_pages.pdf').to_s, &:size)).to eq 2
    end

    it 'removes the pages after the block' do
      paths = described_class.pages(pdf_path) { |rendered| rendered }
      expect(paths.none? { |path| File.exist?(path) }).to be true
    end

    it 'raises when ghostscript exceeds the deadline' do
      stub_const('PdfRasterizer::TIMEOUT', 0)
      expect { described_class.pages(pdf_path) { nil } }.to raise_error(PdfRasterizer::Error)
    end

    it 'raises when ghostscript renders no pages' do
      allow(described_class).to receive(:run_with_deadline).and_return(true)
      expect { described_class.pages(pdf_path) { nil } }.to raise_error(PdfRasterizer::Error)
    end

    it 'raises when the file can not be rendered' do
      expect { described_class.pages(files.join('user_import.csv').to_s) { nil } }.to raise_error(PdfRasterizer::Error)
    end
  end
end
