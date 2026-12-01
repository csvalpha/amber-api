# frozen_string_literal: true

class V1::BookResource < V1::ApplicationResource
  self.model = Book

  with_timestamps

  attribute :title, :string, writable: true
  attribute :author, :string, writable: true
  attribute :description, :string, writable: true
  attribute :isbn, :string, writable: true
  attribute :cover_photo, :string, readable: false, writable: true # Write-only
  attribute :cover_photo_url, :string, writable: false do
    @object.cover_photo.url
  end

  searchable_fields :title, :author, :description, :isbn
end
