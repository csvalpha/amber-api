require 'rails_helper'

RSpec.describe Form::ClosedQuestionAnswerPolicy, type: :policy do
  subject(:policy) { described_class }

  let(:user) { build_stubbed(:user) }
  let(:response) { build_stubbed(:response, user:) }

  permissions :destroy? do
    describe 'when closed question option is not owned' do
      it { expect(policy).not_to permit(user, build_stubbed(:closed_question_answer)) }
    end

    describe 'when closed question option is owned' do
      it do
        expect(policy).to permit(user, build_stubbed(:closed_question_answer,
                                                     response:))
      end
    end

    describe 'when with permission' do
      let(:record_permission) { 'form/closed_question_answer.destroy' }
      let(:user) { create(:user, user_permission_list: [record_permission]) }

      it do
        expect(policy).to permit(user, build_stubbed(:closed_question_answer,
                                                     response:))
      end
    end
  end

  describe 'the response of a new answer' do
    let(:user) { create(:user) }

    it { expect(described_class.new(user, Form::ClosedQuestionAnswer).create_with_response?(build(:response, user:))).to be true }
    it { expect(described_class.new(user, Form::ClosedQuestionAnswer).create_with_response?(build(:response))).to be false }
    it { expect(described_class.new(user, Form::ClosedQuestionAnswer).replace_response?(build(:response))).to be false }

    context 'when the user may update all answers' do
      let(:user) { create(:user, user_permission_list: %w[form/closed_question_answer.update]) }

      it { expect(described_class.new(user, Form::ClosedQuestionAnswer).create_with_response?(build(:response))).to be true }
    end
  end
end
