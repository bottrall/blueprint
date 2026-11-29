# frozen_string_literal: true

require 'test_helper'

describe RuboCop::Cop::Bottrall::NoHistoryComments do
  include CopHelper

  def cop_class = RuboCop::Cop::Bottrall::NoHistoryComments

  it 'leaves a non-prose comment alone' do
    assert_empty offenses("run # rubocop:todo Style/Foo -- the API demands it\n")
  end

  it 'ignores words quoted as code' do
    assert_empty offenses("# Reads `rubocop:todo` directives.\n")
  end

  %w[is are be been being was were].each do |verb|
    it "leaves the passive \"#{verb} used to\" alone" do
      assert_empty offenses("# The cache #{verb} used to skip the read.\n")
    end
  end

  it 'leaves a lowercase word before a two-part number alone' do
    assert_empty offenses("# Waits up to 2.5 seconds.\n")
  end

  it 'leaves a comment about the present alone' do
    assert_empty offenses("# The API rejects an empty list.\n")
  end

  ['previously', 'no longer', 'for now', 'yet', 'TODO', 'FIXME', 'used to'].each do |phrase|
    it "flags #{phrase}" do
      assert_equal [1], offense_lines("# It #{phrase} reads the file.\n")
    end
  end

  it 'matches a phrase in any case' do
    assert_equal [1], offense_lines("# Previously read the file.\n")
  end

  it 'flags a capitalized tool name with a version' do
    assert_equal [1], offense_lines("# Steep 2.1 reports this.\n")
  end

  it 'flags a lowercase tool name with a three-part version' do
    assert_equal [1], offense_lines("# Checked against oxlint 1.93.0.\n")
  end

  it 'explains what to do instead' do
    assert_equal ['Say what the code does now: drop the history, TODO or tool version, ' \
                  'and file an issue for work left to do. ' \
                  "If the comment explains something the code can't show, refactor the code so it's obvious."],
                 offenses("# TODO: retry\n").map(&:message)
  end
end
