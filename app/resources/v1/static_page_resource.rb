# frozen_string_literal: true

class V1::StaticPageResource < V1::ApplicationResource
  self.model = StaticPage

  with_timestamps

  # Override id attribute to accept string slugs instead of just integers
  attribute :id, :string

  attribute :title, :string, writable: true
  attribute :content, :string, writable: true
  attribute :content_camofied, :string, writable: false do
    camofy(@object['content'])
  end
  attribute :slug, :string, writable: false
  attribute :publicly_visible, :boolean, writable: true
  attribute :category, :string, writable: true

  searchable_fields :title, :content

  # Support friendly_id slugs for lookup by ID
  filter :id, :string do
    eq do |scope, value|
      # Accept FriendlyId slugs as well as numeric ids
      ids = Array(value).filter_map do |key|
        scope.friendly.find(key).id
      rescue ActiveRecord::RecordNotFound
        nil
      end
      scope.where(id: ids)
    end
  end

  # Support friendly_id slugs
  def base_scope
    super.friendly
  end
end
