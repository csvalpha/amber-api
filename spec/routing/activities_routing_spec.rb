require 'rails_helper'

describe 'activities routing' do
  it 'no longer routes POST /v1/activities/:id/generate_alias' do
    expect(post: '/v1/activities/1/generate_alias').not_to be_routable
  end

  it 'still routes GET /v1/activities/:id' do
    expect(get: '/v1/activities/1').to route_to(controller: 'v1/activities', action: 'show', id: '1')
  end
end
