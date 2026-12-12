class V2::Forum::PostResource < V2::ApplicationResource
  attribute :message, :string
  attribute :message_camofied, :string, only: [:readable] do
    camofy(@object.message)
  end
  attribute :thread_id, :integer, only: %i[writable filterable]

  belongs_to :author, resource: V2::UserResource
  belongs_to :thread, resource: V2::Forum::ThreadResource

  searchable :message

  sets_author
end
