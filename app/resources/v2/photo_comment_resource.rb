class V2::PhotoCommentResource < V2::ApplicationResource
  attribute :content, :string
  attribute :photo_id, :integer, only: %i[writable filterable]

  belongs_to :photo
  belongs_to :author, resource: V2::UserResource

  sets_author
end
