# frozen_string_literal: true

class V1::PermissionsUsersResource < V1::ApplicationResource
  self.model = PermissionsUsers

  with_timestamps

  belongs_to :permission
  belongs_to :user, resource: V1::UserResource
end
