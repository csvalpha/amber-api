# frozen_string_literal: true

class V1::PhotosController < V1::ApplicationController
  include GraphitiCrud

  before_action :doorkeeper_authorize!, except: %i[index show album_photos]

  graphiti_resource V1::PhotoResource

  # GET /photo_albums/:id/photos (was a jsonapi-resources related resource)
  def album_photos
    album = PhotoAlbum.find(params[:id])
    authorize album, :show?

    # Same scoping as the photos index, limited to this album
    @graphiti_context = context.merge(action: 'index')
    with_graphiti_context do
      photos = resource_class.all(graphiti_params.except(:id), album_scope(album))
      render json: photos.to_jsonapi
    end
  end

  private

  def album_scope(album)
    resource_class.new.base_scope.where(photo_album: album)
  end
end
