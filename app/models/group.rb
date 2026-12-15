class Group < ApplicationRecord
  mount_base64_uploader :avatar, AvatarUploader
  has_paper_trail skip: [:avatar]

  has_many :memberships, inverse_of: :group, dependent: :destroy
  has_many :users, through: :memberships
  has_many :active_users, lambda {
    where('start_date <= :now AND (end_date > :now OR
             memberships.end_date IS NULL)', now: Time.zone.now)
  },
           through: :memberships, source: :user
  has_many :groups_permissions, class_name: 'GroupsPermissions', dependent: :destroy
  has_many :permissions, through: :groups_permissions
  has_many :mail_aliases
  has_many :articles

  scope :active, lambda {
    joins(:memberships).merge(Membership.active).distinct
  }
  scope :active_groups_for_user, lambda { |user|
    joins(:memberships).merge(Membership.active)
                       .where(memberships: { user_id: user.id })
  }

  timestamp_flag :administrative
  # Whether the group can be chosen as the committee of a declaration
  timestamp_flag :declarations_allowed

  validates :name, presence: true
  validates :kind, presence: true, inclusion: {
    in: %w[bestuur commissie dispuut genootschap groep huis kiemgroep werkgroep kring lichting
           curiositas zal]
  }
end
