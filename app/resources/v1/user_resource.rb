# frozen_string_literal: true

class V1::UserResource < V1::ApplicationResource # rubocop:disable Metrics/ClassLength
  self.model = User

  with_timestamps

  # Writable/readable rules mirror the old jsonapi-resources
  # `creatable_fields` and `fetchable_fields`. Readable guards receive the
  # serialized user, writable guards look at the user being updated
  # (`writing_record`, set by the controller).

  # Always visible
  attribute :username, :string
  attribute :first_name, :string, writable: :user_can_create_or_update?
  attribute :last_name_prefix, :string, writable: :user_can_create_or_update?
  attribute :last_name, :string, writable: :user_can_create_or_update?
  attribute :full_name, :string
  attribute :nickname, :string, writable: true
  attribute :avatar_url, :string do
    @object.avatar.url
  end
  attribute :avatar_thumb_url, :string do
    @object.avatar.thumb.url
  end
  attribute :avatar, :string, readable: false, writable: true # Write-only for uploads

  # Visible to users with update permission and the user themself
  attribute :login_enabled, :boolean, readable: :update_or_me?, writable: :can_toggle_login?
  attribute :otp_required, :boolean, readable: :update_or_me?, writable: :writing_me?
  attribute :activated_at, :datetime, readable: :update_or_me?
  attribute :emergency_contact, :string, readable: :update_or_me?, writable: true
  attribute :emergency_number, :string, readable: :update_or_me?, writable: true
  attribute :ifes_data_sharing_preference, :boolean, readable: :update_or_me?, writable: :writing_me?
  attribute :info_in_almanak, :boolean, readable: :update_or_me?, writable: :writing_me?
  attribute :almanak_subscription_preference, :string, readable: :update_or_me?, writable: true
  attribute :digtus_subscription_preference, :string, readable: :update_or_me?, writable: true
  attribute :user_details_sharing_preference, :string, readable: :update_or_me?, writable: :writing_me?
  attribute :allow_sofia_sharing, :boolean, readable: :update_or_me?, writable: :writing_me?
  attribute :sidekiq_access, :boolean, readable: :update_or_me?, writable: :writing_me?
  attribute :setup_complete, :boolean, readable: :update_or_me?, writable: :writing_me?

  attribute :picture_publication_preference, :string, readable: :read_or_me?, writable: :writing_me?

  # Personal details, depending on the user's sharing preference
  attribute :email, :string, readable: :read_user_details_or_sofia?, writable: true
  attribute :birthday, :date, readable: :read_user_details_or_sofia?, writable: :user_can_create_or_update?
  attribute :address, :string, readable: :read_user_details_not_sofia?, writable: true
  attribute :postcode, :string, readable: :read_user_details_not_sofia?, writable: true
  attribute :city, :string, readable: :read_user_details_not_sofia?, writable: true
  attribute :phone_number, :string, readable: :read_user_details_not_sofia?, writable: true
  attribute :food_preferences, :string, readable: :read_user_details_not_sofia?, writable: true
  attribute :vegetarian, :boolean, readable: :read_user_details_not_sofia?, writable: true
  attribute :study, :string, readable: :read_user_details_not_sofia?, writable: true
  attribute :start_study, :date, readable: :read_user_details_not_sofia?, writable: true
  attribute :trailer_drivers_license, :boolean, readable: :read_user_details_not_sofia?, writable: true

  # Only for the user themself
  attribute :ical_secret_key, :string, readable: :me?
  attribute :ical_categories, :array_of_strings, readable: :me?, writable: :writing_me?
  attribute :password, :string, readable: false, writable: :writing_me?

  # Relationships
  to_many_through :groups, resource: V1::GroupResource
  to_many_through :active_groups, resource: V1::GroupResource
  has_many :memberships
  has_many :mail_aliases
  has_many :mandates, resource: V1::Debit::MandateResource, always_include_resource_ids: true
  to_many_through :group_mail_aliases, resource: V1::MailAliasResource
  to_many_through :permissions, resource: V1::PermissionResource
  to_many_through :photos, resource: V1::PhotoResource
  to_many_through :user_permissions, resource: V1::PermissionResource, writable: :user_can_create_or_update?

  # Filters
  scope_filter(:upcoming_birthdays) do |scope|
    hidden_ids = scope.reject { |user| read_user_details?(user) }.map(&:id)
    scope.upcoming_birthdays.where.not(id: hidden_ids)
  end

  scope_filter(:me) { |scope| scope.where(id: current_user_or_application&.id) }

  filter :group, :string do
    eq do |scope, value|
      scope.active_users_for_group(Group.find_by(name: value))
    end
  end

  searchable_fields :email, :first_name, :last_name, :last_name_prefix, :nickname, :study

  # Callbacks
  before_save only: [:create] do |model|
    model.assign_attributes(User.activation_token_hash)
    model.username = model.generate_username
  end

  after_commit only: [:create] do |model|
    UserMailer.account_creation_email(model).deliver_later if model.login_enabled
  end

  # Scope with eager loading for index
  def base_scope
    scope = super
    scope = scope.includes(:mandates) if index_action?
    scope
  end

  private

  # Readable guards (receive the serialized user)
  def me?(model)
    current_user.present? && model == current_user
  end

  def update_or_me?(model)
    self.class.update_permission? || me?(model)
  end

  def read_or_me?(model)
    read_permission?(model) || me?(model)
  end

  def read_user_details?(model)
    return false unless current_user

    model.user_details_sharing_preference == 'all_users' ||
      (read_or_me?(model) && model.user_details_sharing_preference == 'members_only') ||
      update_or_me?(model)
  end

  def read_user_details_or_sofia?(model)
    (read_user_details?(model) && !application_is_sofia?) ||
      (application_is_sofia? && model.allow_sofia_sharing)
  end

  def read_user_details_not_sofia?(model)
    read_user_details?(model) && !application_is_sofia?
  end

  # Writable guards (no arguments; look at the user being updated)
  def writing_me?
    current_user.present? && writing_record == current_user
  end

  def can_toggle_login?
    user_can_create_or_update? && !writing_me?
  end

  def application_is_sofia?
    current_application.present? && current_application.scopes.to_a.include?('sofia')
  end
end
