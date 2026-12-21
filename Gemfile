source 'https://rubygems.org'

gem 'active_model_otp', '~> 2.3', '>= 2.3.4'
gem 'bcrypt', '~> 3.1', '>= 3.1.22'
gem 'bootsnap', '~> 1.27'
gem 'carrierwave', '~> 3.1', '>= 3.1.4'
gem 'carrierwave-base64', '~> 2.11'
gem 'carrierwave-bombshelter', '~> 0.2', '>= 0.2.2'
gem 'case_transform', '~> 0.2'
gem 'counter_culture', '~> 3.14'
gem 'csv', '~> 3.3', '>= 3.3.7'
gem 'doorkeeper', '~> 5.9', '>= 5.9.10'
gem 'doorkeeper-i18n', '~> 5.2', '>= 5.2.9'
gem 'exifr', '~> 1.5', '>= 1.5.1'
gem 'friendly_id', '~> 5.7'
gem 'graphiti', '~> 2.2', '>= 2.2.3'
gem 'http', '~> 6.0', '>= 6.0.5'
gem 'iban-tools', '~> 1.2.1'
gem 'icalendar', '~> 2.14'
gem 'improvmx', '~> 0.2.1'
gem 'jsonapi-authorization', '~> 3.0', '>= 3.0.2'
gem 'jsonapi-resources', '~> 0.9.1'
gem 'message_bus', '~> 5.1'
gem 'mini_magick', '~> 5.4', '>= 5.4.1'
gem 'paper_trail', '~> 16.0'
gem 'paranoia', '~> 3.1'
gem 'pg', '~> 1.7', '>= 1.7.1'
gem 'phonelib', '~> 0.11', '>= 0.11.2'
gem 'prawn', '~> 2.5'
gem 'puma', '~> 7.2', '>= 7.2.4'
gem 'pundit', '~> 2.5', '>= 2.5.2'
# jsonapi-resources is not compatible with rack 3.1 (deprecated :unprocessable_entity status)
gem 'rack', '< 3.1'
gem 'rack-attack', '~> 6.8'
gem 'rack-cors', '~> 3.0', require: 'rack/cors'
gem 'rails', '~> 7.2.3', '>= 7.2.3.2'
gem 'rails-i18n', '~> 7.0', '>= 7.0.10'
gem 'redis', '~> 5.4', '>= 5.4.1'
gem 'roo', '~> 4.0'
gem 'ruby-filemagic', '~> 0.7', '>= 0.7.3'
gem 'rubyzip', '~> 3.7', '>= 3.7.1'
gem 'sentry-rails', '~> 5.28', '>= 5.28.1'
gem 'sentry-ruby', '~> 5.28', '>= 5.28.1'
gem 'sentry-sidekiq', '~> 5.28', '>= 5.28.1'
gem 'sepa_king', '~> 0.14'
gem 'sidekiq', '~> 7.3', '>= 7.3.10'
gem 'sidekiq-scheduler', '~> 6.0', '>= 6.0.2'
gem 'validates_timeliness', '~> 7.2.0'
gem 'vpim', '~> 24.2', '>= 24.2.20'

group :development, :test do
  gem 'awesome_print', '~> 1.9', '>= 1.9.2'
  gem 'brakeman', '~> 7.1', '>= 7.1.2', require: false
  gem 'bullet', '~> 8.3', '>= 8.3.1'
  gem 'colorize', '~> 1.1'
  gem 'consistency_fail'
  gem 'dotenv-rails', '~> 3.2'
  gem 'factory_bot_rails', '~> 6.5', '>= 6.5.1'
  gem 'faker', '~> 3.8'
  gem 'fuubar', '~> 2.5', '>= 2.5.1'
  gem 'pry-byebug', '~> 3.12', require: false
  gem 'pry-rails', '~> 0.3', '>= 0.3.11'
  gem 'rack-mini-profiler', '~> 5.0', '>= 5.0.2', require: false
  gem 'rb-readline', '~> 0.5', '>= 0.5.5', require: false
end

group :development do
  gem 'better_errors', '~> 2.10', '>= 2.10.1'
  gem 'binding_of_caller', '~> 2.0'
  gem 'listen', '~> 3.10', '>= 3.10.1'
  gem 'mina', '~> 1.2', '>= 1.2.5'
  gem 'spring', '~> 4.7'
  gem 'spring-commands-rspec', '~> 1.0', '>= 1.0.4'
  gem 'spring-watcher-listen', '~> 2.1'
end

group :test do
  gem 'guard-rspec', '~> 4.7', '>= 4.7.3', require: false
  gem 'pdf-inspector', '~> 1.3', require: 'pdf/inspector'
  gem 'rspec-rails', '~> 8.1'
  gem 'rubocop', '~> 1.93', require: false
  gem 'rubocop-factory_bot', '~> 2.28', require: false
  gem 'rubocop-performance', '~> 1.27', require: false
  gem 'rubocop-rails', '~> 2.38', require: false
  gem 'rubocop-rspec', '~> 3.11', require: false
  gem 'rubocop-rspec_rails', '~> 2.33', require: false
  gem 'simplecov', '~> 1.3', '>= 1.3.2', require: false
  gem 'simplecov-lcov', '~> 0.9', require: false
  gem 'terminal-notifier-guard', '~> 1.7'
  gem 'timecop', '~> 0.9', '>= 0.9.12'
  gem 'vcr', '~> 6.4', '>= 6.4.1'
  gem 'webmock', '~> 3.42'
end

# Windows does not include zoneinfo files, so bundle the tzinfo-data gem
gem 'tzinfo-data', platforms: %i[windows jruby]
