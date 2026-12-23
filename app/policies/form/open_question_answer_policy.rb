module Form
  class OpenQuestionAnswerPolicy < ApplicationPolicy
    def update?
      owner? || super
    end

    private

    def owner?
      record.response.user == user
    end
  end
end
