# frozen_string_literal: true

class V1::MembershipResource < V1::ApplicationResource
  self.model = Membership

  with_timestamps

  attribute :start_date, :date, writable: true
  attribute :end_date, :date, writable: true
  attribute :function, :string, writable: true

  belongs_to :user, resource: V1::UserResource, writable: true
  belongs_to :group, writable: true

  before_save do |model|
    model.start_date ||= Date.current
  end
end
