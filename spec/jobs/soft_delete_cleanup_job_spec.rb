require 'rails_helper'

RSpec.describe SoftDeleteCleanupJob do
  describe '#perform' do
    subject(:job) { described_class.perform_now }

    let(:record) { create(:activity) }
    let(:destroyed_record) { create(:activity, deleted_at: 1.day.ago) }
    let(:old_record) { create(:activity, deleted_at: 2.years.ago) }

    before do
      record
      destroyed_record
      old_record
    end

    it { expect { job }.not_to change(Activity, :count) }
    it { expect { job }.to change(Activity.with_deleted, :count).by(-1) }

    context 'with an old soft-deleted form response with answers' do
      let(:open_question) { create(:open_question) }
      let(:response) { create(:response, form: open_question.form) }
      let(:answer) { create(:open_question_answer, response:, question: open_question) }

      before do
        answer
        response.reload.destroy
        Form::Response.with_deleted.find(response.id).update_columns(deleted_at: 3.years.ago) # rubocop:disable Rails/SkipsModelValidations
        Form::OpenQuestionAnswer.with_deleted.find(answer.id).update_columns(deleted_at: 3.years.ago) # rubocop:disable Rails/SkipsModelValidations
      end

      it { expect { job }.not_to raise_error }

      it do
        job
        expect(Form::Response.with_deleted.exists?(response.id)).to be false
      end
    end
  end
end
