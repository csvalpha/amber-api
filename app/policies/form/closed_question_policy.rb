module Form
  class ClosedQuestionPolicy < ApplicationPolicy
    def update?
      owner? || super
    end

    def destroy?
      owner? || super
    end

    private

    def owner?
      record.form.owners.include?(user)
    end
  end
end
