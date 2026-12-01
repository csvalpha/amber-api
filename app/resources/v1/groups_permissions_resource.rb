# frozen_string_literal: true

class V1::GroupsPermissionsResource < V1::ApplicationResource
  self.model = GroupsPermissions

  with_timestamps

  belongs_to :permission
  belongs_to :group
end
