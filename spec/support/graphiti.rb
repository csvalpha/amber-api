# v2 request specs send their writes as a JSON:API document, like amber-ui (ember-data) does.
# The shared request examples call post/put/patch with a params hash; this turns it into JSON.
module Requests
  module JsonApiWrites
    %i[post put patch].each do |verb|
      define_method(verb) do |uri, params = {}, env = {}, &block|
        return super(uri, params, env, &block) unless json_body?(params)

        super(uri, params.to_json, env.merge('CONTENT_TYPE' => 'application/vnd.api+json'), &block)
      end
    end

    private

    def json_body?(params)
      params.is_a?(Hash) && params.values.none?(Rack::Test::UploadedFile)
    end
  end
end

# The Graphiti context of a v2 resource spec: what a V2 controller offers to its resources
GraphitiTestContext = Struct.new(:current_user, :current_application) do
  def pundit_user
    current_user || current_application
  end
end

# For v2 resource specs (type: :graphiti_resource): `records` runs the resource with `params`,
# as `current_user` (nil by default)
RSpec.shared_context 'with graphiti resource' do
  let(:params) { {} }
  let(:current_user) { nil }
  let(:current_application) { nil }

  around do |example|
    Graphiti.with_context(GraphitiTestContext.new(current_user, current_application), :index) { example.run }
  end

  def records
    described_class.all(params).data
  end
end

RSpec.configure do |config|
  config.include Requests::JsonApiWrites, type: :request, version: 2
  config.include_context 'with graphiti resource', type: :graphiti_resource
end
