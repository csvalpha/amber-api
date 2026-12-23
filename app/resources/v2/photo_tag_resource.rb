class V2::PhotoTagResource < V2::ApplicationResource
  attribute :x, :big_decimal
  attribute :y, :float
  attribute :photo_id, :integer, only: %i[writable filterable]
  attribute :tagged_user_id, :integer, only: %i[writable filterable]
  attribute :author_id, :integer, only: [:filterable]

  belongs_to :photo
  belongs_to :author, resource: V2::UserResource
  belongs_to :tagged_user, resource: V2::UserResource

  sets_author
end
