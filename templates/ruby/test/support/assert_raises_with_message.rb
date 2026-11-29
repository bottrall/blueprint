# frozen_string_literal: true

require 'minitest'

module Minitest::Assertions
  # One assertion, where `error = assert_raises(...)` followed by an assertion
  # on `error` counts as two.
  def assert_raises_with_message(klass, message, &)
    assert_equal(message, assert_raises(klass, &).message)
  end
end
