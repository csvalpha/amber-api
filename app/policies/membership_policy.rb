class MembershipPolicy < ApplicationPolicy
  class Scope < ApplicationPolicy::Scope
    # Without the read permission you still see your own memberships
    def resolve
      return scope if user_can_read?
      return scope.none unless user

      scope.where(user:)
    end
  end
end
