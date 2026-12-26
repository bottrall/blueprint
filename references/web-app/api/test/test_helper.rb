# frozen_string_literal: true

require 'minitest'
require 'minitest/spec'
require 'skyward'
require 'stringio'
require 'support/assert_raises_with_message'
require 'support/test_order'
require 'support/test_order_reporter'

ENV['DATABASE_URL'] = 'sqlite://:memory:'

test_report = $stdout
$stdout = StringIO.new
Skyward::ORM::Connection::SESSION.without_check { require_relative '../app' }
$stdout = test_report
require 'minitest/autorun'
Skyward.migrate(File.expand_path('../db/migrate', __dir__))

Minitest::Test.include(Skyward::ORM::Transactional)

Minitest.register_plugin(TestOrder) if ENV.key?('TEST_ORDER_REPORT')
