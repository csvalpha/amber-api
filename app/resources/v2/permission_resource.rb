class V2::PermissionResource < V2::ApplicationResource
  attribute :name, :string, writable: false do
    CaseTransform.dash(@object.name)
  end

  # The permissions a user has, directly or through a group they are currently in (User#permissions)
  filter :effective_user_id, :integer do
    eq do |scope, user_ids|
      direct = PermissionsUsers.where(user_id: user_ids).select(:permission_id, :user_id)
      via_groups = GroupsPermissions.joins(group: :memberships).merge(Membership.active)
                                    .where(memberships: { user_id: user_ids })
                                    .select('groups_permissions.permission_id', 'memberships.user_id')
      scope.joins("INNER JOIN (#{direct.to_sql} UNION #{via_groups.to_sql}) effective " \
                  'ON effective.permission_id = permissions.id')
           .select('permissions.*', 'effective.user_id AS effective_user_id')
    end
  end
end
