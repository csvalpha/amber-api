class DeclarationPolicy < ApplicationPolicy
  class Scope < Scope
    def resolve
      if user_can_read?
        scope
      elsif user
        scope.where(user:)
      else
        scope.none
      end
    end
  end

  def index?
    user.present?
  end

  def show?
    owner? || super
  end

  def create?
    user.present?
  end

  # Members may change their own declaration until it is handled, the treasurer until it is paid or rejected.
  # Which fields may change once (partially) paid is enforced in the model.
  def update?
    return record.pending? if owner? && !treasurer?(:update)

    treasurer?(:update) && !record.paid? && !record.rejected?
  end

  def destroy?
    return record.pending? if owner? && !treasurer?(:destroy)

    treasurer?(:destroy) && (record.pending? || (record.approved? && record.transactions.none?))
  end

  def approve?
    treasurer?(:update) && record.pending?
  end

  def reject?
    approve?
  end

  # Once approved, also when (partially) paid: booking is independent of the payment
  def book?
    treasurer?(:update) && record.approved_at.present? && !record.rejected?
  end

  def mark_manually_paid?
    treasurer?(:update) && record.settleable?
  end

  # Only the treasurer can declare for another member (see V1::DeclarationResource.creatable_fields)
  def create_with_user?(_user)
    treasurer?(:update)
  end

  def create_with_group?(_group)
    true
  end

  # Defining these replaces the update? check on the relationship endpoints, so they repeat it
  def replace_group?(_group)
    update?
  end

  def remove_group?
    update?
  end

  def receipt?
    show?
  end

  def pdf?
    show? && record.approved_at.present? && !record.rejected?
  end

  private

  def owner?
    user.present? && record.user_id == user.id
  end

  def treasurer?(action)
    user&.permission?(action, record) || false
  end
end
