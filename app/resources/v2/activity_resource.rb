class V2::ActivityResource < V2::ApplicationResource
  attribute :title, :string
  attribute :description, :string
  attribute :description_camofied, :string, only: [:readable] do
    camofy(@object.description)
  end
  attribute :price, :big_decimal
  attribute :location, :string
  attribute :start_time, :datetime
  attribute :end_time, :datetime
  attribute :category, :string
  attribute :publicly_visible, :boolean
  attribute :cover_photo, :string, only: [:writable]
  attribute :cover_photo_url, :string, only: [:readable] do
    @object.cover_photo.url
  end
  attribute :form_id, :integer, only: %i[writable filterable]
  attribute :group_id, :integer, only: %i[writable filterable]

  belongs_to :form, resource: V2::Form::FormResource
  belongs_to :author, resource: V2::UserResource
  belongs_to :group

  searchable :title, :description, :location

  filter :upcoming, :boolean do
    eq { |scope, value| value ? scope.upcoming : scope }
  end

  filter :closing, :boolean do
    eq { |scope, value| value ? scope.closing : scope }
  end

  sort :form_respond_until, :datetime do |scope, direction|
    scope.left_joins(:form).order(Form::Form.arel_table[:respond_until].public_send(direction))
  end

  sets_author
  requires_group_membership
end
