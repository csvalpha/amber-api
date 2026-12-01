# frozen_string_literal: true

class V1::MailAliasResource < V1::ApplicationResource
  self.model = MailAlias

  with_timestamps

  attribute :email, :string, writable: true
  attribute :moderation_type, :string, writable: true
  attribute :description, :string, writable: true
  attribute :smtp_enabled, :boolean, writable: true
  attribute :last_received_at, :datetime, readable: :model_update_permission?

  belongs_to :group, writable: true
  belongs_to :user, resource: V1::UserResource, writable: true
  belongs_to :moderator_group, resource: V1::GroupResource, writable: true

  searchable_fields :email, :description
end
