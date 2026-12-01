# frozen_string_literal: true

class V1::PhotoCommentResource < V1::ApplicationResource
  self.model = PhotoComment

  with_timestamps

  attribute :content, :string, writable: true

  belongs_to :photo, writable: true
  belongs_to :author, resource: V1::UserResource

  before_save only: [:create] do |model|
    model.author_id = current_user.id
  end
end
