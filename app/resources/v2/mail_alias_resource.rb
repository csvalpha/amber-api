class V2::MailAliasResource < V2::ApplicationResource
  attribute :email, :string
  attribute :moderation_type, :string
  attribute :description, :string
  flag_attribute :smtp_enabled
  attribute :last_received_at, :datetime, writable: false, readable: :can_update?, sortable: :can_update?
  attribute :group_id, :integer, only: %i[writable filterable]
  attribute :user_id, :integer, only: %i[writable filterable]
  attribute :moderator_group_id, :integer, only: %i[writable filterable]

  belongs_to :group
  belongs_to :user
  belongs_to :moderator_group, resource: V2::GroupResource

  searchable :email, :description

  # Like v1: only members of the moderator group (or who may update all aliases) choose it
  requires_group_membership(:moderator_group)

  # The mail aliases of the groups a user is currently a member of (User#group_mail_aliases)
  filter :active_member_id, :integer do
    eq do |scope, user_ids|
      scope.joins(group: :memberships).merge(Membership.active).where(memberships: { user_id: user_ids })
           .select('mail_aliases.*', 'memberships.user_id AS active_member_id').distinct
    end
  end

  def can_update?
    current_user&.permission?(:update, MailAlias)
  end
end
