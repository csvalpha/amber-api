# frozen_string_literal: true

class V1::GroupResource < V1::ApplicationResource
  self.model = Group

  with_timestamps

  attribute :name, :string, writable: :user_can_create_or_update?
  attribute :avatar_url, :string do
    @object.avatar.url
  end
  attribute :avatar_thumb_url, :string do
    @object.avatar.thumb.url
  end
  attribute :description, :string, readable: :authenticated_user?, writable: true
  attribute :description_camofied, :string, readable: :authenticated_user? do
    camofy(@object['description'])
  end
  attribute :kind, :string, readable: :authenticated_user?, writable: :user_can_create_or_update?
  attribute :recognized_at_gma, :string, readable: :authenticated_user?, writable: :user_can_create_or_update?
  attribute :rejected_at_gma, :string, readable: :authenticated_user?, writable: :user_can_create_or_update?
  attribute :administrative, :boolean, readable: :authenticated_user?, writable: :user_can_create_or_update?
  attribute :avatar, :string, readable: false, writable: true # Write-only for uploads

  to_many_through :users, resource: V1::UserResource
  has_many :memberships
  has_many :mail_aliases
  to_many_through :permissions, resource: V1::PermissionResource, writable: :user_can_create_or_update?
  has_many :articles

  scope_filter(:active, &:active)

  filter :kind, :string

  filter :administrative, :boolean

  searchable_fields :name
end
