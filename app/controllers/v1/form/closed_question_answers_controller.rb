# frozen_string_literal: true

module V1::Form
  class ClosedQuestionAnswersController < V1::ApplicationController
    include GraphitiCrud

    graphiti_resource V1::Form::ClosedQuestionAnswerResource

    private

    # Radio question answers are unique per question, so re-answering restores
    # the answer for that question. Checkbox answers are unique per option.
    def find_record_to_recreate
      response_id = relationship_id(:response)
      option_id = relationship_id(:option)
      return unless response_id && option_id

      question = Form::ClosedQuestionOption.find(option_id).question
      keys = question.radio_question? ? { question_id: question.id } : { option_id: }
      Form::ClosedQuestionAnswer.only_deleted.find_by(response_id:, **keys)
    end
  end
end
