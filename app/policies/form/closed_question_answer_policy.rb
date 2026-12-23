module Form
  class ClosedQuestionAnswerPolicy < ApplicationPolicy
    def destroy?
      owner? || super
    end

    private

    def owner?
      record.response.user == user
    end
  end
end
