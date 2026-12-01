# frozen_string_literal: true

module V1::Form
  class OpenQuestionAnswersController < V1::ApplicationController
    include GraphitiCrud

    graphiti_resource V1::Form::OpenQuestionAnswerResource

    private

    # An open question has one answer per response.
    def find_record_to_recreate
      response_id = relationship_id(:response)
      question_id = relationship_id(:question)
      return unless response_id && question_id

      Form::OpenQuestionAnswer.only_deleted.find_by(response_id:, question_id:)
    end
  end
end
