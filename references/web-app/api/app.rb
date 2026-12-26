# frozen_string_literal: true

# rbs_inline: enabled

require_relative 'boot'

App = Skyward.app(docs: ENV['RACK_ENV'] == 'development', title: '{{name}}', on_error: ErrorReporter) do |app|
  app.mount HealthAPI.new, at: '/api'

  if ENV['RACK_ENV'] == 'production'
    app.static '/assets', from: 'public/assets', cache_control: { public: true, max_age: 31_536_000, immutable: true }
    app.static '/', from: 'public', fallback: 'index.html'
  end
end #: Skyward::API::_RackApp
