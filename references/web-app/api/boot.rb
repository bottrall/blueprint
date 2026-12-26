# frozen_string_literal: true

# rbs_inline: enabled

require 'sentry-ruby'
require 'skyward'
require 'zeitwerk'

loader = Zeitwerk::Loader.new
loader.push_dir("#{__dir__}/lib")
loader.push_dir("#{__dir__}/modules")
loader.inflector.inflect('health_api' => 'HealthAPI')
loader.enable_reloading if ENV['RACK_ENV'] == 'development'
loader.setup
loader.eager_load

Skyward.connect(ENV.fetch('DATABASE_URL', "sqlite://#{__dir__}/db/{{name}}.sqlite3"))

Sentry.init do |config|
  config.app_dirs_pattern = %r{(lib|modules)/}
  config.hub_isolation_level = :fiber
  config.traces_sampler = TraceSampler.method(:call).to_proc
end
