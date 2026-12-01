# frozen_string_literal: true

class V1::PhotoResource < V1::ApplicationResource
  self.model = Photo

  with_timestamps

  attribute :image_url, :string, writable: false
  attribute :image_thumb_url, :string, writable: false do
    @object.image.thumb.url
  end
  attribute :image_medium_url, :string, writable: false do
    @object.image.medium.url
  end
  attribute :amount_of_comments, :integer, writable: false do
    @object.comments.size
  end
  attribute :amount_of_tags, :integer, writable: false do
    @object.tags.size
  end
  attribute :exif_make, :string, writable: false
  attribute :exif_model, :string, writable: false
  attribute :exif_date_time_original, :datetime, writable: false
  attribute :exif_exposure_time, :string, writable: false
  attribute :exif_aperture_value, :string, writable: false
  attribute :exif_iso_speed_ratings, :string, writable: false
  attribute :exif_copyright, :string, writable: false
  attribute :exif_lens_model, :string, writable: false
  attribute :exif_focal_length, :integer, writable: false

  scope_filter(:with_comments, &:with_comments)

  scope_filter(:with_tags, &:with_tags)

  belongs_to :photo_album
  belongs_to :uploader, resource: V1::UserResource
  has_many :comments, resource: V1::PhotoCommentResource
  has_many :tags, resource: V1::PhotoTagResource
end
