# frozen_string_literal: true

require 'test_helper'

describe RuboCop::Cop::Bottrall::HeaderComment do
  include CopHelper

  def cop_class = RuboCop::Cop::Bottrall::HeaderComment

  def method_of(header: "# The API rejects an empty list.\n", name: 'run', body: "  step\n")
    "#{header}def #{name}\n#{body}end\n"
  end

  def offense_spans(...)
    offenses(...).map { |offense| [offense.line, offense.last_line] }
  end

  it 'leaves a comment a blank line above the method alone' do
    assert_empty offenses(method_of(header: "# The API rejects an empty list.\n\n"))
  end

  it 'leaves a trailing comment on the line above alone' do
    assert_empty offenses(method_of(header: "setup # the slow path\n"))
  end

  it 'leaves a non-prose header alone' do
    assert_empty offenses(method_of(header: "# rubocop:disable Style/Foo -- the API demands it\n"))
  end

  it "leaves the method's @rbs block alone" do
    assert_empty offenses(method_of(header: "# @rbs items: Array[String]\n# @rbs return: void\n"))
  end

  it 'leaves a comment on the first line inside the method alone' do
    assert_empty offenses(method_of(header: '', body: "  # The API rejects an empty list.\n  step\n"))
  end

  it 'flags a header on a method of one line' do
    assert_equal [1], offense_lines(method_of)
  end

  it 'flags a header on an empty method' do
    assert_equal [1], offense_lines(method_of(body: ''))
  end

  it 'flags a header on an endless method' do
    assert_equal [1], offense_lines("# The API rejects an empty list.\ndef run = step\n")
  end

  it 'flags a header on a singleton method' do
    assert_equal [1], offense_lines(method_of(name: 'self.run'))
  end

  it 'flags a header of several lines once, over all of them' do
    assert_equal [[1, 3]], offense_spans(method_of(header: "# The API rejects\n#\n# an empty list.\n"))
  end

  it "flags the prose above the method's @rbs block but not the block" do
    assert_equal [[1, 1]], offense_spans(method_of(header: "# The API rejects an empty list.\n# @rbs return: void\n"))
  end

  it 'explains what to do instead' do
    assert_equal ['Put the why at the line it explains. ' \
                  'A why about the whole method goes on the first line inside it, not above it: ' \
                  'rbs-inline copies a comment above a method into sig/generated. ' \
                  "If the comment explains something the code can't show, refactor the code so it's obvious."],
                 offenses(method_of).map(&:message)
  end
end
