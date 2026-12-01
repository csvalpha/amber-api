# frozen_string_literal: true

class V1::Forum::PostResource < V1::ApplicationResource
  self.model = Forum::Post

  with_timestamps

  attribute :message, :string, writable: true
  attribute :message_camofied, :string, writable: false do
    camofy(@object['message'])
  end

  belongs_to :author, resource: V1::UserResource
  belongs_to :thread, resource: V1::Forum::ThreadResource, writable: true

  filter :thread, :integer

  searchable_fields :message

  before_save only: [:create] do |model|
    model.author_id = current_user.id
  end
end
