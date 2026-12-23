class AlumniContributionPolicy < ApplicationPolicy
  class Scope < ApplicationPolicy::Scope
    # Without the read permission you only see your own contribution
    def resolve
      return scope if user_can_read?
      return scope.none unless user

      scope.where(user:)
    end
  end

  # Every user may list, the scope limits it to their own contribution
  def index?
    user.present?
  end

  def show?
    user_can_read?
  end

  def create?
    user_can_create?
  end

  def update?
    user_can_update?
  end

  def destroy?
    user_can_update?
  end

  private

  def user_can_read?
    user&.permission?(:read, record) || record.user == user
  end

  def user_can_create?
    user&.permission?(:create, record)
  end

  def user_can_update?
    user&.permission?(:update, record) || record.user == user
  end
end
