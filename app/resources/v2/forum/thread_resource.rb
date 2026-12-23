class V2::Forum::ThreadResource < V2::ApplicationResource
  attribute :title, :string
  attribute :closed_at, :datetime, writable: :manage_threads?
  attribute :amount_of_posts, :integer, only: [:readable] do
    @object.posts.size
  end
  attribute :read, :boolean, only: [:readable] do
    @resource.read?(@object)
  end
  attribute :category_id, :integer, only: %i[writable filterable]

  belongs_to :author, resource: V2::UserResource
  belongs_to :category, resource: V2::Forum::CategoryResource
  has_many :posts, resource: V2::Forum::PostResource

  searchable :title

  sets_author

  def manage_threads?
    current_user&.permission?(:create, Forum::Thread) || current_user&.permission?(:update, Forum::Thread)
  end

  def resolve(scope)
    super.tap { |threads| remember_read_state(threads) }
  end

  # Whether the current user read up to the last post (Forum::Thread#read?), for a page of threads at once
  def read?(thread)
    read_state.fetch(thread.id) { remember_read_state([thread]).fetch(thread.id) }
  end

  private

  def read_state
    @read_state ||= {}
  end

  def remember_read_state(threads)
    ids = threads.map(&:id)
    last_posts = Forum::Post.where(thread_id: ids).group(:thread_id).maximum(:id)
    read_posts = current_user ? Forum::ReadThread.where(user: current_user, thread_id: ids).pluck(:thread_id, :post_id).to_h : {}
    read_state.merge!(ids.index_with { |id| read_posts[id] == last_posts[id] })
  end
end
