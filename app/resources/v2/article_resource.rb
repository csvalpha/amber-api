class V2::ArticleResource < V2::ApplicationResource
  attribute :title, :string
  attribute :content, :string
  attribute :content_camofied, :string, only: [:readable] do
    camofy(@object.content)
  end
  attribute :publicly_visible, :boolean
  flag_attribute :pinned, writable: :can_update?
  attribute :cover_photo, :string, only: [:writable]
  attribute :cover_photo_url, :string, only: [:readable] do
    @object.cover_photo.url
  end
  attribute :amount_of_comments, :integer, only: [:readable] do
    @object.comments.size
  end
  attribute :author_name, :string, only: [:readable] do
    @object.group ? @object.group.name : @object.author.full_name
  end
  attribute :avatar_thumb_url, :string, only: [:readable] do
    (@object.group || @object.author).avatar.thumb.url
  end
  attribute :group_id, :integer, only: %i[writable filterable]

  belongs_to :author, resource: V2::UserResource
  belongs_to :group
  has_many :comments, resource: V2::ArticleCommentResource

  searchable :title, :content

  sets_author
  requires_group_membership

  def can_update?
    current_user&.permission?(:update, Article)
  end
end
