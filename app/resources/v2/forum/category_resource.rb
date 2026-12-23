class V2::Forum::CategoryResource < V2::ApplicationResource
  attribute :name, :string
  attribute :amount_of_threads, :integer, only: [:readable] do
    @object.threads.size
  end

  has_many :threads, resource: V2::Forum::ThreadResource

  searchable :name
end
