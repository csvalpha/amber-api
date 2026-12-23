require 'net/http'

# Public, and not a JSON:API resource: it has no model, so it does not use V2::ApplicationController
class V2::DailyVersesController < ApplicationController
  def index
    data = Rails.cache.fetch('daily_verse', expires_in: ttl_to_midnight) do
      parse_verse(retrieve_verse)
    end
    render json: data
  end

  private

  def retrieve_verse # rubocop:disable Metrics/AbcSize
    uri = URI.parse('http://feed.dagelijkswoord.nl/api/json/1.0/')
    request = Net::HTTP::Get.new(uri.request_uri, 'Content-Type' => 'application/json')
    request.basic_auth(Rails.application.config.x.daily_verse_user,
                       Rails.application.config.x.daily_verse_password)
    JSON.parse(Net::HTTP.new(uri.host, uri.port).request(request).body)
  end

  def parse_verse(response)
    data = response['data'][0]
    copyright = ActionView::Base.full_sanitizer.sanitize(response['copyrights']['nbv21'])
    reference = ActionView::Base.full_sanitizer.sanitize(data['source'])
    content = ActionView::Base.full_sanitizer.sanitize(data['text']['nbv21'])
    { data: [{ id: 1, type: 'daily_verse', attributes:
      { copyright:, reference:, content: } }] }
  end

  def ttl_to_midnight
    24.hours.seconds - Time.zone.now.seconds_since_midnight
  end
end
