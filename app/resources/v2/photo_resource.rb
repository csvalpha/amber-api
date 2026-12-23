class V2::PhotoResource < V2::ApplicationResource
  attribute :image_url, :string, only: [:readable] do
    @object.image.url
  end
  attribute :image_thumb_url, :string, only: [:readable] do
    @object.image.thumb.url
  end
  attribute :image_medium_url, :string, only: [:readable] do
    @object.image.medium.url
  end
  attribute :amount_of_comments, :integer, only: [:readable] do
    @object.comments.size
  end
  attribute :amount_of_tags, :integer, only: [:readable] do
    @object.tags.size
  end
  %i[exif_make exif_model exif_exposure_time exif_aperture_value exif_iso_speed_ratings
     exif_copyright exif_lens_model].each do |exif|
    attribute exif, :string, writable: false
  end
  attribute :exif_date_time_original, :datetime, writable: false
  attribute :exif_focal_length, :integer, writable: false
  attribute :photo_album_id, :integer, only: [:filterable]

  belongs_to :photo_album
  belongs_to :uploader, resource: V2::UserResource
  has_many :comments, resource: V2::PhotoCommentResource
  has_many :tags, resource: V2::PhotoTagResource

  filter :with_comments, :boolean do
    eq { |scope, value| value ? scope.with_comments : scope }
  end

  filter :with_tags, :boolean do
    eq { |scope, value| value ? scope.with_tags : scope }
  end
end
