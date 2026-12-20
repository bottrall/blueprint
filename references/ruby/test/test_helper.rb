# frozen_string_literal: true

require 'minitest/autorun'
require 'minitest/spec'
require '{{require_path}}'
require 'support/assert_raises_with_message'
require 'support/test_order'
require 'support/test_order_reporter'

Minitest.register_plugin(TestOrder) if ENV.key?('TEST_ORDER_REPORT')
