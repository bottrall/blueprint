# frozen_string_literal: true

$LOAD_PATH.unshift(File.expand_path('../lib', __dir__))

require 'json'
require 'minitest/autorun'
require 'minitest/spec'
require 'support/workflow'
require 'upkeep'

if ENV.key?('TEST_ORDER_REPORT')
  require_relative '../../packages/rubocop-bottrall/test/support/test_order'
  require_relative '../../packages/rubocop-bottrall/test/support/test_order_reporter'
  Minitest.register_plugin(TestOrder)
else
  Minitest::Spec.parallelize_me!
end
