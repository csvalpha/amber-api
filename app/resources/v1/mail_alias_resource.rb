class V1::MailAliasResource < V1::ApplicationResource
  attributes :email, :moderation_type, :description, :last_received_at
  timestamp_flag_attribute :smtp_enabled

  has_one :group, always_include_linkage_data: true
  has_one :user, always_include_linkage_data: true
  has_one :moderator_group, always_include_linkage_data: true

  def fetchable_fields
    return super - [:last_received_at] unless update_permission?

    super
  end

  def self.creatable_fields(_context)
    %i[email moderation_type moderator_group description smtp_enabled group user]
  end

  def self.searchable_fields
    %i[email description]
  end
end
