module Form
  class ResponsePolicy < ApplicationPolicy
    def destroy?
      super || (record.user == user)
    end
  end
end
