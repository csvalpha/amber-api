# frozen_string_literal: true

class V1::PhotoTagResource < V1::ApplicationResource
  self.model = PhotoTag

  with_timestamps

  attribute :x, :float, writable: true
  attribute :y, :float, writable: true

  belongs_to :photo, writable: true
  belongs_to :author, resource: V1::UserResource
  belongs_to :tagged_user, resource: V1::UserResource, writable: true

  before_save only: [:create] do |model|
    model.author_id = current_user.id
  end
end
