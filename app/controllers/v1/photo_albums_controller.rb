class V1::PhotoAlbumsController < V1::ApplicationController
  before_action :doorkeeper_authorize!, except: %i[index show]

  include PhotoAlbumActions
end
