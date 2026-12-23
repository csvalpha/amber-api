class MembershipPolicy < ApplicationPolicy
  class Scope < ApplicationPolicy::Scope
    # Without the read permission you still see your own memberships
    def resolve
      return scope if user_can_read?
      return scope.none unless user

      scope.where(user:)
    end
  end

  def create_with_user?(_user)
    true
  end

  def replace_user?(_user)
    true
  end

  def create_with_group?(_group)
    true
  end

  def replace_group?(_group)
    true
  end
end
