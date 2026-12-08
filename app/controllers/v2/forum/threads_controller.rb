class V2::Forum::ThreadsController < V2::ApplicationController
  before_action :set_model, only: %i[mark_read]

  def mark_read
    authorize @model, :show?

    read_thread = Forum::ReadThread.where(thread: @model, user: current_user).first_or_create
    read_thread.update(post: @model.posts.last)
    head :no_content
  end
end
