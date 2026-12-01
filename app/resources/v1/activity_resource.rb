# frozen_string_literal: true

class V1::ActivityResource < V1::ApplicationResource
  self.model = Activity

  with_timestamps

  attribute :title, :string, writable: true
  attribute :description, :string, writable: true
  attribute :description_camofied, :string, writable: false do
    camofy(@object['description'])
  end
  attribute :price, :float, writable: true
  attribute :location, :string, writable: true
  attribute :start_time, :datetime, writable: true
  attribute :end_time, :datetime, writable: true
  attribute :category, :string, writable: true
  attribute :publicly_visible, :boolean, writable: true
  attribute :cover_photo_url, :string, writable: false do
    @object.cover_photo.url
  end
  attribute :cover_photo, :string, readable: false, writable: true # Write-only for uploads

  belongs_to :form, resource: V1::Form::FormResource, writable: true
  belongs_to :author, resource: V1::UserResource
  belongs_to :group, writable: true

  scope_filter(:upcoming, &:upcoming)

  scope_filter(:closing, &:closing)

  filter :group, :integer do
    eq do |scope, value|
      scope.where(group_id: value)
    end
  end

  sort :form_respond_until, :datetime do |scope, direction|
    scope.joins(:form).order("form_forms.respond_until #{direction}")
  end

  searchable_fields :title, :description, :location

  before_save only: [:create] do |model|
    model.author_id = current_user.id
  end

  before_save do |model|
    user_is_member_of_group?(model)
  end

  private

  def user_is_member_of_group?(model)
    return true unless model.group
    return true if current_user.permission?(:update, model)
    return false if current_user.current_group_member?(model.group)

    raise AmberError::NotMemberOfGroupError
  end
end
