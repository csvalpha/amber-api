class V2::Forum::ThreadResource < V2::ApplicationResource
  attribute :title, :string
  attribute :closed_at, :datetime, writable: :manage_threads?
  attribute :amount_of_posts, :integer, only: [:readable] do
    @object.posts.size
  end
  attribute :read, :boolean, only: [:readable] do
    @object.read?(current_user)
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
end
