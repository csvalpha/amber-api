class V2::StaticPageResource < V2::ApplicationResource
  attribute :title, :string
  attribute :content, :string
  attribute :content_camofied, :string, only: [:readable] do
    camofy(@object.content)
  end
  attribute :slug, :string, writable: false
  attribute :publicly_visible, :boolean
  attribute :category, :string

  searchable :title, :content

  # A static page is found by its id or by its (current or former) slug: /v2/static_pages/statuten
  filter :id, :string do
    eq do |scope, keys|
      former_slugs = FriendlyId::Slug.where(sluggable_type: 'StaticPage', slug: keys).select(:sluggable_id)
      scope.where(id: keys.filter_map { |key| Integer(key, exception: false) })
           .or(scope.where(slug: keys)).or(scope.where(id: former_slugs))
    end
  end
end
