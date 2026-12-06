# frozen_string_literal: true

require 'test_helper'

describe RuboCop::Cop::Bottrall::RequireDisableReason do
  include CopHelper

  def cop_class = RuboCop::Cop::Bottrall::RequireDisableReason

  it 'flags a disable without a reason' do
    assert_equal [1], offense_lines("run # rubocop:disable Style/Foo\n")
  end

  it 'flags a todo without a reason' do
    assert_equal [1], offense_lines("# rubocop:todo Style/Foo\n")
  end

  it 'flags a disable whose separator has no reason after it' do
    assert_equal [1], offense_lines("run # rubocop:disable Style/Foo --\n")
  end

  it 'allows a disable with a reason' do
    assert_empty offenses("run # rubocop:disable Style/Foo -- the API demands it\n")
  end

  it 'ignores an enable directive' do
    assert_empty offenses("# rubocop:enable Style/Foo\n")
  end

  it 'flags a coverage exclusion without a reason' do
    assert_equal [1], offense_lines("# simplecov:disable branch\n")
  end

  it 'flags an inline coverage exclusion without a reason' do
    assert_equal [1], offense_lines("run # simplecov:disable branch\n")
  end

  it 'allows a coverage exclusion with a reason' do
    assert_empty offenses("run # simplecov:disable branch -- a tripwire\n")
  end

  it 'ignores a coverage enable directive' do
    assert_empty offenses("# simplecov:enable branch\n")
  end

  it 'ignores a nocov marker after code, which SimpleCov does not read' do
    assert_equal [2], offense_lines("run # :nocov:\n# :nocov:\n")
  end

  it 'flags an opening nocov marker without a reason' do
    assert_equal [1], offense_lines("# :nocov:\nrun\n# :nocov:\n")
  end

  it 'allows an opening nocov marker with a reason' do
    assert_empty offenses("# :nocov: -- a tripwire\nrun\n# :nocov:\n")
  end

  it 'flags the opening marker of each nocov block, since alternate markers open and close a block' do
    assert_equal [4], offense_lines("# :nocov: -- a tripwire\nrun\n# :nocov:\n# :nocov:\nrun\n# :nocov:\n")
  end

  it 'explains how to add a reason' do
    assert_equal ['Add a reason to the disable directive: end it with `-- <reason>`.'],
                 offenses("# rubocop:disable Style/Foo\n").map(&:message)
  end

  it 'explains how to add a reason to a coverage exclusion' do
    assert_equal ['Add a reason to the coverage exclusion: end it with `-- <reason>`.'],
                 offenses("# simplecov:disable\n").map(&:message)
  end
end
