class V2::ArticlesController < V2::ApplicationController
  before_action :doorkeeper_authorize!, except: %i[index show]
end
