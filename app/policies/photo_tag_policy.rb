class PhotoTagPolicy < ApplicationPolicy
  def update?
    user_is_owner? || user_is_tagged? || super
  end

  def destroy?
    user_is_owner? || user_is_tagged? || super
  end

  private

  def user_is_owner?
    record.author == user
  end

  def user_is_tagged?
    record.tagged_user == user
  end
end
