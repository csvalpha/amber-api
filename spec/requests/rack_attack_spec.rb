require 'rails_helper'

# Login attempts are limited per IP and per username on every path of the OAuth token endpoint.
# Rack::Attack is not in the middleware of the test environment, so the throttle rules are run directly.
describe Rack::Attack do
  def discriminator(throttle, path)
    env = Rack::MockRequest.env_for(path, method: 'POST', params: { username: 'jan' }, 'REMOTE_ADDR' => '10.0.0.1')
    described_class.throttles.fetch(throttle).block.call(described_class::Request.new(env))
  end

  %w[/oauth/token /v1/oauth/token /oauth/token.json /oauth/token.a-b /oauth/token/].each do |path|
    it "counts logins on #{path} per IP and per username" do
      expect([discriminator('logins/ip', path), discriminator('logins/username', path)]).to eq(%w[10.0.0.1 jan])
    end
  end

  %w[/oauth/tokens /v2/users /oauth/token/info].each do |path|
    it "does not count #{path} as a login" do
      expect([discriminator('logins/ip', path), discriminator('logins/username', path)]).to eq([nil, nil])
    end
  end
end
