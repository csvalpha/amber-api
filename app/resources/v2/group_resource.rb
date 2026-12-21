class V2::GroupResource < V2::ApplicationResource
  attribute :name, :string, writable: :manage_groups?
  attribute :description, :string, readable: :signed_in?
  attribute :description_camofied, :string, only: [:readable], readable: :signed_in? do
    camofy(@object.description)
  end
  attribute :kind, :string, readable: :signed_in?, writable: :manage_groups?
  attribute :recognized_at_gma, :string, readable: :signed_in?, writable: :manage_groups?
  attribute :rejected_at_gma, :string, readable: :signed_in?, writable: :manage_groups?
  flag_attribute :administrative, readable: :signed_in?, writable: :manage_groups?
  # Only groups the treasurer marked can be chosen as the committee of a declaration
  flag_attribute :declarations_allowed, readable: :signed_in?, writable: :manage_groups?
  attribute :avatar, :string, only: [:writable]
  attribute :avatar_url, :string, only: [:readable] do
    @object.avatar.url
  end
  attribute :avatar_thumb_url, :string, only: [:readable] do
    @object.avatar.thumb.url
  end
  attribute :permission_ids, :array_of_integers, only: [:writable], writable: :manage_groups?

  many_to_many :users, foreign_key: { memberships: :group_id }
  many_to_many :permissions, foreign_key: { groups_permissions: :group_id }
  has_many :memberships
  has_many :mail_aliases
  has_many :articles

  searchable :name

  filter :kind, :string

  filter :active, :boolean do
    eq { |scope, value| value ? scope.active : scope }
  end

  filter :administrative, :boolean do
    eq { |scope, value| value ? scope.administrative : scope.where(administrative_at: nil) }
  end

  filter :declarations_allowed, :boolean do
    eq { |scope, value| value ? scope.declarations_allowed : scope.where(declarations_allowed_at: nil) }
  end

  # The groups a user is currently a member of (User#active_groups)
  filter :active_user_id, :integer do
    eq do |scope, user_ids|
      scope.joins(:memberships).merge(Membership.active).where(memberships: { user_id: user_ids })
           .select('groups.*', 'memberships.user_id AS active_user_id').distinct
    end
  end

  def signed_in?
    current_user.present?
  end

  def manage_groups?
    current_user&.permission?(:create, Group) || current_user&.permission?(:update, Group)
  end
end
