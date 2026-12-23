class PermissionPolicy < ApplicationPolicy
  class Scope < ApplicationPolicy::Scope
    # Without the read permission you still see the permissions you have yourself (User#permissions)
    def resolve
      return scope if user_can_read?
      return scope.none unless user

      scope.where(id: user.permission_ids)
    end
  end
end
