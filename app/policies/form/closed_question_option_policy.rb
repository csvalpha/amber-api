module Form
  class ClosedQuestionOptionPolicy < ApplicationPolicy
    def update?
      owner? || super
    end

    def destroy?
      owner? || super
    end

    private

    def owner?
      record.question.form.owners.include?(user)
    end
  end
end
