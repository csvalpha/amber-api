require 'rails_helper'

RSpec.describe Declaration do
  subject(:declaration) { build(:declaration) }

  describe '#valid?' do
    it { expect(declaration).to be_valid }
    it { expect(build(:declaration, :with_receipt)).to be_valid }

    context 'when without an amount' do
      subject(:declaration) { build(:declaration, amount: nil) }

      it { expect(declaration).not_to be_valid }
    end

    context 'when with a zero amount' do
      subject(:declaration) { build(:declaration, amount: 0) }

      it { expect(declaration).not_to be_valid }
    end

    context 'when with a negative amount' do
      subject(:declaration) { build(:declaration, amount: -30) }

      it { expect(declaration).to be_valid }
    end

    context 'when without a description' do
      subject(:declaration) { build(:declaration, description: nil) }

      it { expect(declaration).not_to be_valid }
    end

    context 'when without a purchase date' do
      subject(:declaration) { build(:declaration, purchase_date: nil) }

      it { expect(declaration).not_to be_valid }
    end

    context 'when with a purchase date in the future' do
      subject(:declaration) { build(:declaration, purchase_date: 1.day.from_now) }

      it { expect(declaration).not_to be_valid }
    end

    context 'when without a receipt and without a reason' do
      subject(:declaration) { build(:declaration, missing_receipt_reason: nil) }

      it { expect(declaration).not_to be_valid }
    end

    context 'when with a receipt and a reason' do
      subject(:declaration) { build(:declaration, :with_receipt, missing_receipt_reason: 'kwijt') }

      it { expect(declaration).not_to be_valid }
    end

    context 'when the reason for the missing receipt is too long' do
      subject(:declaration) { build(:declaration, missing_receipt_reason: 'a' * 1001) }

      it { expect(declaration).not_to be_valid }
    end

    context 'when rejected without a reason' do
      subject(:declaration) { build(:declaration, :rejected, rejection_reason: nil) }

      it { expect(declaration).not_to be_valid }
    end

    context 'when the remarks are too long' do
      subject(:declaration) { build(:declaration, remarks: 'a' * 1001) }

      it { expect(declaration).not_to be_valid }
    end

    context 'when with a group that allows declarations' do
      subject(:declaration) { build(:declaration, group: create(:group, declarations_allowed: true)) }

      it { expect(declaration).to be_valid }
    end

    context 'when with a group that does not allow declarations' do
      subject(:declaration) { build(:declaration, group: create(:group, declarations_allowed: false)) }

      it { expect(declaration).not_to be_valid }
    end

    context 'when with an unknown status' do
      subject(:declaration) { build(:declaration, status: 'unknown') }

      it { expect(declaration).not_to be_valid }
    end
  end

  describe 'settled declarations' do
    let(:declaration) { create(:declaration, :approved, amount: 30) }

    before do
      create(:transaction, declaration:, user: declaration.user, amount: -10)
      declaration.update!(status: :partially_paid)
    end

    it { expect(declaration.paid_amount).to eq 10 }
    it { expect(declaration.open_amount).to eq 20 }
    it { expect(declaration.update(include_in_next_collection: false)).to be true }
    it { expect(declaration.update(description: 'Iets anders')).to be false }

    context 'when lowering the amount below the paid amount' do
      before { declaration.update_column(:status, 'approved') } # rubocop:disable Rails/SkipsModelValidations

      it { expect(declaration.update(amount: 5)).to be false }
    end
  end

  describe '.settleable' do
    let(:approved) { create(:declaration, :approved) }
    let(:partially_paid) { create(:declaration, :approved, status: :partially_paid) }

    before do
      create(:declaration)
      create(:declaration, :approved, include_in_next_collection: false)
      create(:declaration, :rejected)
    end

    it { expect(described_class.settleable).to contain_exactly(approved, partially_paid) }
  end

  describe '.in_fiscal_year' do
    let!(:first_day) { create(:declaration, purchase_date: Date.new(2025, 8, 1)) }
    let!(:last_day) { create(:declaration, purchase_date: Date.new(2026, 7, 31)) }

    before do
      create(:declaration, purchase_date: Date.new(2025, 7, 31))
      create(:declaration, purchase_date: Date.new(2026, 8, 1))
    end

    it { expect(described_class.in_fiscal_year(2025)).to contain_exactly(first_day, last_day) }
  end

  describe '#book!' do
    let(:declaration) { create(:declaration, :approved) }
    let(:treasurer) { create(:user) }

    it { expect(declaration.book!(' 2026-0142 ', treasurer)).to be true }

    it { expect { declaration.book!('2026-0142', treasurer) }.not_to(change(declaration, :status)) }

    it 'stores the booking' do
      declaration.book!('2026-0142', treasurer)
      expect(declaration).to have_attributes(booking_number: '2026-0142', booked_by: treasurer, booked?: true)
    end

    it { expect(declaration.book!('', treasurer)).to be false }
    it { expect(declaration.book!(142, treasurer)).to be false }
    it { expect(declaration.book!('x' * 51, treasurer)).to be false }
  end

  describe '#fiscal_year' do
    it { expect(build(:declaration, purchase_date: Date.new(2025, 8, 1)).fiscal_year).to eq 2025 }
    it { expect(build(:declaration, purchase_date: Date.new(2026, 7, 31)).fiscal_year).to eq 2025 }
  end

  describe 'a negative declaration' do
    let(:declaration) { create(:declaration, amount: -30) }

    before { create(:mandate, user: declaration.user) }

    it { expect(declaration.approve!(create(:user))).to be true }

    it 'is open for the whole amount once approved' do
      declaration.approve!(create(:user))
      expect(declaration.open_amount).to eq(-30)
    end

    context 'when partially charged' do
      before do
        declaration.approve!(create(:user))
        create(:transaction, declaration:, user: declaration.user, amount: 10)
      end

      it { expect(declaration.paid_amount).to eq(-10) }
      it { expect(declaration.open_amount).to eq(-20) }
    end
  end

  describe 'paid by Alpha' do
    let(:declaration) { create(:declaration, amount: 25, paid_by_alpha: true) }

    it { expect(declaration.open_amount).to eq 0 }

    context 'when approved' do
      before { declaration.approve!(create(:user)) }

      it 'is settled without a mandate' do
        expect(declaration).to be_paid
      end

      it { expect(declaration.approved_at).to be_present }
      it { expect(declaration.include_in_next_collection).to be false }
      it { expect(described_class.settleable).not_to include(declaration) }
      it { expect(declaration.update(paid_by_alpha: false)).to be false }
    end

    context 'when approved after it was loaded' do
      it 'reads the status from the database' do
        stale = described_class.find(declaration.id)
        declaration.approve!(create(:user))
        expect(stale.update(paid_by_alpha: false)).to be false
      end
    end

    context 'when still pending' do
      it { expect(declaration.update(paid_by_alpha: false)).to be true }
    end
  end

  describe '#approve!' do
    let(:declaration) { create(:declaration) }
    let(:approver) { create(:user) }

    context 'when the user has an active mandate' do
      before do
        create(:mandate, user: declaration.user)
        declaration.approve!(approver)
      end

      it { expect(declaration).to be_approved }
      it { expect(declaration.approved_by).to eq approver }
      it { expect(declaration.approved_at).to be_present }
      it { expect(declaration.include_in_next_collection).to be true }
    end

    context 'when the user has no active mandate' do
      it { expect(declaration.approve!(approver)).to be false }

      it do
        declaration.approve!(approver)
        expect(declaration.errors[:user]).to be_present
      end
    end
  end

  describe '#mark_manually_paid!' do
    let(:declaration) { create(:declaration, :approved, amount: 30) }
    let(:payer) { create(:user) }

    before do
      create(:transaction, declaration:, user: declaration.user, amount: -10)
      declaration.update!(status: :partially_paid)
      declaration.mark_manually_paid!(payer)
    end

    it { expect(declaration).to be_paid }
    it { expect(declaration.manually_paid_amount).to eq 20 }
    it { expect(declaration.paid_amount).to eq 30 }
    it { expect(declaration.open_amount).to eq 0 }
    it { expect(declaration.manually_paid_by).to eq payer }
    it { expect(declaration.manually_paid_at).to be_present }
    it { expect(declaration.include_in_next_collection).to be false }
  end

  describe '#reject!' do
    let(:declaration) { create(:declaration) }

    it { expect(declaration.reject!('Geen geldige bon')).to be true }
    it { expect(declaration.reject!(nil)).to be false }
  end

  describe 'pdf upload' do
    let(:declaration) { create(:declaration, :approved) }

    before { declaration }

    it { expect { create(:declaration, :approved) }.to have_enqueued_job(DeclarationPdfJob) }
    it { expect { create(:declaration) }.not_to have_enqueued_job(DeclarationPdfJob) }
    it { expect { declaration.update!(amount: 12) }.to have_enqueued_job(DeclarationPdfJob) }
    it { expect { declaration.update!(include_in_next_collection: false) }.not_to have_enqueued_job(DeclarationPdfJob) }
    it { expect { declaration.update!(remarks: 'Voor de borrel') }.to have_enqueued_job(DeclarationPdfJob) }

    it 'uploads the pdf when a declaration paid by Alpha is approved' do
      paid_by_alpha = create(:declaration, paid_by_alpha: true)
      expect { paid_by_alpha.approve!(create(:user)) }.to have_enqueued_job(DeclarationPdfJob)
    end
  end
end
