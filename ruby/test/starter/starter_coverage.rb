# frozen_string_literal: true

require 'simplecov'

SimpleCov.start do
  root File.expand_path('../../../templates/ruby', __dir__)
  coverage_dir File.expand_path('../../tmp/starter_coverage', __dir__)
  enable_coverage :branch
  filters.clear
  cover 'rakelib/**/*.rb', 'test/support/**/*.rb'
  skip(/_test\.rb\z/)
  minimum_coverage branch: 100
end
