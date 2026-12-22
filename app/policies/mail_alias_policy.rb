class MailAliasPolicy < ApplicationPolicy
  class Scope < ApplicationPolicy::Scope
    # Without the read permission you still see your own aliases and those of your current groups
    def resolve
      return scope if user_can_read?
      return scope.none unless user

      scope.where(user:).or(scope.where(group_id: Group.active_groups_for_user(user).select(:id)))
    end
  end

  def create_with_group?(_group)
    true
  end

  def replace_group?(_group)
    true
  end

  def create_with_user?(_user)
    true
  end

  def replace_user?(_user)
    true
  end
end
