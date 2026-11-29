# frozen_string_literal: true

require 'test_helper'

describe RuboCop::Cop::Bottrall::NoTestComments do
  include CopHelper

  def cop_class = RuboCop::Cop::Bottrall::NoTestComments

  it 'leaves a non-prose comment alone' do
    assert_empty offenses("# frozen_string_literal: true\n")
  end

  it 'flags each prose comment' do
    assert_equal [1, 2], offense_lines("# Builds the fixture.\nrun # the slow path\n")
  end

  it 'explains what to do instead' do
    assert_equal ["Don't comment a test: say it in the test's name or an assertion message. " \
                  "If the comment explains something the code can't show, refactor the code so it's obvious."],
                 offenses("# Builds the fixture.\n").map(&:message)
  end
end
