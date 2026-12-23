class PollPolicy < ApplicationPolicy
  def update?
    user_is_owner? || super
  end

  private

  def user_is_owner?
    record.author == user
  end
end
