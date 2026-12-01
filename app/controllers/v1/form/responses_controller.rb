# frozen_string_literal: true

module V1::Form
  class ResponsesController < V1::ApplicationController
    include GraphitiCrud

    graphiti_resource V1::Form::ResponseResource

    private

    # A user has one response per form; answering again restores the old one.
    def find_record_to_recreate
      form_id = relationship_id(:form)
      return unless form_id

      Form::Response.only_deleted.find_by(user: current_user, form_id:)
    end
  end
end
