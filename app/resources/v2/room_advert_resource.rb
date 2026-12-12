class V2::RoomAdvertResource < V2::ApplicationResource
  attribute :house_name, :string
  attribute :contact, :string
  attribute :location, :string
  attribute :available_from, :date
  attribute :description, :string
  attribute :description_camofied, :string, only: [:readable] do
    camofy(@object.description)
  end
  attribute :publicly_visible, :boolean
  attribute :cover_photo, :string, only: [:writable]
  attribute :cover_photo_url, :string, only: [:readable] do
    @object.cover_photo.url
  end
  attribute :author_name, :string, only: [:readable] do
    @object.author.full_name
  end

  belongs_to :author, resource: V2::UserResource

  sets_author
end
