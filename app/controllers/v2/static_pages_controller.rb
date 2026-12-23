class V2::StaticPagesController < V2::ApplicationController
  before_action :doorkeeper_authorize!, except: %i[index show]
end
