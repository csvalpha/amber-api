# frozen_string_literal: true

class V1::BoardRoomPresenceResource < V1::ApplicationResource
  self.model = BoardRoomPresence

  with_timestamps

  attribute :start_time, :datetime, writable: true
  attribute :end_time, :datetime, writable: true
  attribute :status, :string, writable: true

  belongs_to :user, resource: V1::UserResource

  scope_filter(:current, &:current)

  scope_filter(:future, &:future)

  scope_filter(:current_and_future, &:current_and_future)

  before_save only: [:create] do |model|
    model.user_id = current_user.id
  end
end
