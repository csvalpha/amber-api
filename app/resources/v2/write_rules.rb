# Rules for writes that a resource declares in one line, like v1 checked them in its policies:
#   sets_author                                  author = current user on create
#   requires_group_membership                    only group members may use the group
#   requires_own :response                       only your own response takes an answer
module V2::WriteRules
  extend ActiveSupport::Concern

  class_methods do
    # Sets the author of a new record to the current user
    def sets_author(association = :author)
      before_save(only: [:create]) do |record|
        record.public_send(:"#{association}=", context.current_user)
      end
    end

    # Only members of the group may place a record in it, unless they may update all records (like v1).
    # The group is in the given relationship, e.g. requires_group_membership(:moderator_group).
    # With on_change: true only when the group is chosen, so an owner who left the group can still
    # edit the record (forms, like v1).
    def requires_group_membership(relationship = :group, on_change: false)
      foreign_key = model.reflect_on_association(relationship).foreign_key
      before_save do |record|
        next if on_change && !record.will_save_change_to_attribute?(foreign_key)

        check_group_membership(record, relationship)
      end
    end

    # Only who may update all records places a record on what belongs to someone else, e.g.
    # requires_own(:response): an answer goes on your own response. Checked on every create (also one
    # that restores a deleted record) and when the relationship changes.
    def requires_own(relationship)
      foreign_key = model.reflect_on_association(relationship).foreign_key
      before_save do |record|
        next unless current_action == :create || record.will_save_change_to_attribute?(foreign_key)

        check_owner(record, record.public_send(relationship)&.user)
      end
    end
  end

  private

  def check_group_membership(record, relationship)
    group = record.public_send(relationship)
    return if group.nil? || current_user.permission?(:update, record) || current_user.current_group_member?(group)

    raise AmberError::NotMemberOfGroupError, relationship
  end

  def check_owner(record, owner)
    return if owner.nil? || owner == current_user || current_user&.permission?(:update, record)

    raise Pundit::NotAuthorizedError
  end
end
