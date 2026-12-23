class V2::ArticleCommentResource < V2::ApplicationResource
  attribute :content, :string
  attribute :article_id, :integer, only: %i[writable filterable]

  belongs_to :article
  belongs_to :author, resource: V2::UserResource

  sets_author
end
