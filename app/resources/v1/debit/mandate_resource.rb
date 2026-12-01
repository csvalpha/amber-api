# frozen_string_literal: true

class V1::Debit::MandateResource < V1::ApplicationResource
  self.model = Debit::Mandate

  with_timestamps

  attribute :start_date, :date, writable: true
  attribute :end_date, :date, writable: true
  attribute :iban, :string, writable: true
  attribute :iban_holder, :string, writable: true

  belongs_to :user, resource: V1::UserResource, writable: true

  searchable_fields :iban, :iban_holder
end
