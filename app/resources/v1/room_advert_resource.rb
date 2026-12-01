# frozen_string_literal: true

class V1::RoomAdvertResource < V1::ApplicationResource
  self.model = RoomAdvert

  with_timestamps

  attribute :house_name, :string, writable: true
  attribute :contact, :string, writable: true
  attribute :location, :string, writable: true
  attribute :available_from, :date, writable: true
  attribute :description, :string, writable: true
  attribute :description_camofied, :string, writable: false do
    camofy(@object['description'])
  end
  attribute :author_name, :string, writable: false do
    @object.author.full_name
  end
  attribute :cover_photo_url, :string, writable: false do
    @object.cover_photo.url
  end
  attribute :cover_photo, :string, readable: false, writable: true # Write-only
  attribute :publicly_visible, :boolean, writable: true

  belongs_to :author, resource: V1::UserResource

  before_save only: [:create] do |model|
    model.author_id = current_user.id
  end
end
