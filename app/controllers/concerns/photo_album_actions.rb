# Member actions of photo albums, shared by the v1 and v2 API.
# The including controller defines set_model.
module PhotoAlbumActions
  extend ActiveSupport::Concern

  included do
    before_action :set_model, only: %i[dropzone zip]
  end

  def dropzone
    authorize @model

    if new_photo.save
      render json: new_photo, status: :created
    else
      render plain: new_photo.errors.messages[:image].first, status: :unprocessable_entity
    end
  end

  def zip
    authorize @model, :show?

    send_data @model.to_zip
  end

  private

  def new_photo
    @new_photo ||= Photo.new(
      image: params[:file],
      photo_album: @model,
      original_filename: params[:file].try(:original_filename),
      uploader: current_user
    )
  end
end
