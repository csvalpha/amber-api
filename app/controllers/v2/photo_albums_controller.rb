class V2::PhotoAlbumsController < V2::ApplicationController
  before_action :doorkeeper_authorize!, except: %i[index show]

  include PhotoAlbumActions
end
