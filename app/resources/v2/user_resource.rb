# Which fields of a user are visible and editable depends on who asks (the same rules as v1):
# - everyone sees the name, username and avatar
# - the user themselves and user managers see the account settings and preferences
# - personal details (email, address, ...) follow the user's user_details_sharing_preference
# - the Sofia application sees email and birthday of users who allow sharing with Sofia
class V2::UserResource < V2::ApplicationResource # rubocop:disable Metrics/ClassLength
  ACCOUNT_FIELDS = %i[login_enabled otp_required activated_at emergency_contact emergency_number
                      almanak_subscription_preference digtus_subscription_preference
                      user_details_sharing_preference sidekiq_access].freeze
  ACCOUNT_FLAGS = %i[ifes_data_sharing_preference info_in_almanak allow_sofia_sharing setup_complete].freeze

  attribute :username, :string, writable: false
  attribute :first_name, :string, writable: :manage_users?
  attribute :last_name_prefix, :string, writable: :manage_users?
  attribute :last_name, :string, writable: :manage_users?
  attribute :full_name, :string, only: [:readable]
  attribute :nickname, :string
  attribute :avatar, :string, only: [:writable]
  attribute :avatar_url, :string, only: [:readable] do
    @object.avatar.url
  end
  attribute :avatar_thumb_url, :string, only: [:readable] do
    @object.avatar.thumb.url
  end

  # Account settings and preferences
  attribute :login_enabled, :boolean, readable: :me_or_manager?, writable: :manage_other_user?, sortable: false
  attribute :otp_required, :boolean, readable: :me_or_manager?, writable: :me?, sortable: false
  attribute :activated_at, :datetime, readable: :me_or_manager?, writable: false, sortable: false
  attribute :emergency_contact, :string, readable: :me_or_manager?, sortable: false
  attribute :emergency_number, :string, readable: :me_or_manager?, sortable: false
  attribute :almanak_subscription_preference, :string, readable: :me_or_manager?, sortable: false
  attribute :digtus_subscription_preference, :string, readable: :me_or_manager?, sortable: false
  attribute :user_details_sharing_preference, :string, readable: :me_or_manager?, writable: :me?, sortable: false
  # Opens the Sidekiq dashboard (job arguments, retry, delete): only user managers grant it
  attribute :sidekiq_access, :boolean, readable: :me_or_manager?, writable: :manage_users?, sortable: false
  attribute :picture_publication_preference, :string, readable: :me_or_reader?, writable: :me?, sortable: false
  ACCOUNT_FLAGS.each do |flag|
    attribute flag, :boolean, readable: :me_or_manager?, writable: :me?, sortable: false
  end
  attribute :ical_secret_key, :string, readable: :me?, writable: false, sortable: false
  attribute :ical_categories, :array_of_strings, readable: :me?, writable: :me?, sortable: false
  attribute :password, :string, only: [:writable], writable: :me?
  # What a member still owes from a previous collection, financial data: themselves or debit/transaction.read
  attribute :outstanding_amount, :big_decimal, only: [:readable], readable: :me_or_transaction_reader? do
    @resource.outstanding_amount(@object)
  end

  # Personal details
  attribute :email, :string, readable: :email_or_birthday_readable?, sortable: false
  attribute :birthday, :date, readable: :email_or_birthday_readable?, writable: :manage_users?, sortable: false
  %i[address postcode city phone_number food_preferences study].each do |field|
    attribute field, :string, readable: :details_readable?, sortable: false
  end
  attribute :start_study, :date, readable: :details_readable?, sortable: false
  attribute :vegetarian, :boolean, readable: :details_readable?, sortable: false
  attribute :trailer_drivers_license, :boolean, readable: :details_readable?, sortable: false

  attribute :user_permission_ids, :array_of_integers, only: [:writable], writable: :manage_users?

  has_many :memberships
  many_to_many :groups, foreign_key: { memberships: :user_id }
  has_many :active_groups, resource: V2::GroupResource, foreign_key: :active_user_id
  many_to_many :user_permissions, resource: V2::PermissionResource, foreign_key: { permissions_users: :user_id }
  has_many :permissions, foreign_key: :effective_user_id, as: :effective_permissions
  has_many :mail_aliases
  has_many :group_mail_aliases, resource: V2::MailAliasResource, foreign_key: :active_member_id
  has_many :mandates, resource: V2::Debit::MandateResource
  has_many :created_photo_tags, resource: V2::PhotoTagResource, foreign_key: :author_id
  has_many :photo_tags, foreign_key: :tagged_user_id
  many_to_many :photos, foreign_key: { tags: :tagged_user_id }

  searchable :email, :first_name, :last_name, :last_name_prefix, :nickname, :study

  filter :me, :boolean do
    eq { |scope, value| value ? scope.where(id: context.current_user&.id) : scope }
  end

  # e.g. filter[outstanding]=true: members who still owe something from a previous collection
  # Who owes something is financial data: without debit/transaction.read only yourself
  filter :outstanding, :boolean, single: true do
    eq do |scope, value|
      next scope unless value

      scope = scope.where(id: current_user&.id) unless current_user&.permission?(:read, Debit::Transaction)
      scope.where(id: Debit::Transaction.carry_over_outstanding.select(:user_id))
    end
  end

  # Active members of the group with this name, e.g. filter[group]=Leden
  filter :group, :string, single: true do
    eq { |scope, name| scope.active_users_for_group(Group.find_by(name:)) }
  end

  # Only users whose details the current user may see
  filter :upcoming_birthdays, :boolean do
    eq { |scope, value| value ? details_visible(scope.upcoming_birthdays) : scope }
  end

  before_save(only: [:create]) do |user|
    user.assign_attributes(User.activation_token_hash)
    user.username = user.generate_username
  end

  after_save(only: [:create]) do |user|
    UserMailer.account_creation_email(user).deliver_later if user.login_enabled
  end

  # A transaction reader sees what every user of the page still owes: summed in one query
  def resolve(scope)
    super.tap do |users|
      next unless reading? && current_user&.permission?(:read, Debit::Transaction)

      outstanding_amounts.merge!(User.outstanding_amounts(users.map(&:id)))
    end
  end

  def outstanding_amount(user)
    outstanding_amounts.fetch(user.id) { user.outstanding_amount }
  end

  # Guards receive the user being read or written (Graphiti passes it to one-argument guards)
  def me?(user)
    user.present? && user == current_user
  end

  def manage_users?
    current_user&.permission?(:create, User) || current_user&.permission?(:update, User)
  end

  def manage_other_user?(user)
    manage_users? && !me?(user)
  end

  def me_or_manager?(user)
    me?(user) || current_user&.permission?(:update, User)
  end

  def me_or_reader?(user)
    me?(user) || current_user&.permission?(:read, User)
  end

  def me_or_transaction_reader?(user)
    me?(user) || current_user&.permission?(:read, Debit::Transaction) || false
  end

  def details_readable?(user)
    return false if sofia?

    user_details_readable?(user)
  end

  def email_or_birthday_readable?(user)
    return user.allow_sofia_sharing if sofia?

    user_details_readable?(user)
  end

  private

  def outstanding_amounts
    @outstanding_amounts ||= {}
  end

  def user_details_readable?(user)
    return false unless current_user
    return true if me_or_manager?(user) || user.user_details_sharing_preference == 'all_users'

    user.user_details_sharing_preference == 'members_only' && me_or_reader?(user)
  end

  def details_visible(scope)
    return scope.none unless current_user
    return scope if current_user.permission?(:update, User)

    preferences = ['all_users']
    preferences << 'members_only' if current_user.permission?(:read, User)
    scope.where(user_details_sharing_preference: preferences).or(scope.where(id: current_user.id))
  end

  def sofia?
    context.current_application&.scopes.to_a.include?('sofia')
  end
end
