# frozen_string_literal: true

class V1::Forum::ThreadResource < V1::ApplicationResource
  self.model = Forum::Thread

  with_timestamps

  attribute :title, :string, writable: true
  attribute :closed_at, :datetime, writable: :user_can_create_or_update?
  attribute :amount_of_posts, :integer, writable: false do
    @object.posts.size
  end
  attribute :read, :boolean, writable: false do
    @object.read?(current_user)
  end

  belongs_to :author, resource: V1::UserResource
  belongs_to :category, resource: V1::Forum::CategoryResource, writable: true
  has_many :posts, resource: V1::Forum::PostResource

  filter :category, :integer

  searchable_fields :title

  before_save only: [:create] do |model|
    model.author_id = current_user.id
  end
end
