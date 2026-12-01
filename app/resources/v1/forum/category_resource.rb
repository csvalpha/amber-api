# frozen_string_literal: true

class V1::Forum::CategoryResource < V1::ApplicationResource
  self.model = Forum::Category

  with_timestamps

  attribute :name, :string, writable: true
  attribute :amount_of_threads, :integer, writable: false do
    @object.threads.size
  end

  has_many :threads, resource: V1::Forum::ThreadResource, always_include_resource_ids: true

  def base_scope
    scope = super
    scope = scope.includes(:threads) if index_action?
    scope
  end

  searchable_fields :name
end
