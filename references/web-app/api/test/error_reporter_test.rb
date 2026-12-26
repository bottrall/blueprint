# frozen_string_literal: true

require 'test_helper'
require 'sentry/test_helper'

describe ErrorReporter do
  include Sentry::TestHelper

  before { setup_sentry_test }
  after { teardown_sentry_test }

  describe '.call' do
    it 'reports the exception, tagged with the request ID' do
      ErrorReporter.call(KeyError.new, { 'skyward.request_id' => 'request-1' })
      event = last_sentry_event

      assert_equal %w[KeyError request-1], [event.exception.values.first.type, event.tags.fetch(:request_id)]
    end
  end
end
