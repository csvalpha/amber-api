class V2::PhotoAlbumResource < V2::ApplicationResource
  attribute :title, :string
  attribute :date, :date
  attribute :visibility, :string
  attribute :group_id, :integer, only: %i[writable filterable]

  has_many :photos
  belongs_to :author, resource: V2::UserResource
  belongs_to :group

  searchable :title

  filter :without_photo_tags, :boolean do
    eq { |scope, value| value ? scope.without_photo_tags : scope }
  end

  sets_author
  requires_group_membership
end
