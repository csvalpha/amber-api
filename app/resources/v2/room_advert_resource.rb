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
    publisher(@object)&.full_name
  end

  belongs_to :author, resource: V2::UserResource

  sets_author

  # author_name reads the author of every advert
  def resolve(scope)
    super.tap { |records| load_publishers(records) }
  end
end
