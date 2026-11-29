# frozen_string_literal: true

require 'test_helper'

describe RuboCop::Cop::Bottrall::HeaderComment do
  include CopHelper

  def cop_class = RuboCop::Cop::Bottrall::HeaderComment

  def method_of(lines, header: "# The API rejects an empty list.\n", name: 'run')
    "#{header}def #{name}\n#{(1..lines).map { |line| "  step#{line}\n" }.join}end\n"
  end

  it 'leaves a header on a method of three lines alone' do
    assert_empty offenses(method_of(3))
  end

  it 'leaves a header on an empty method alone' do
    assert_empty offenses(method_of(0))
  end

  it 'leaves a comment a blank line above the method alone' do
    assert_empty offenses(method_of(4, header: "# The API rejects an empty list.\n\n"))
  end

  it 'leaves a trailing comment on the line above alone' do
    assert_empty offenses(method_of(4, header: "setup # the slow path\n"))
  end

  it 'leaves a non-prose header alone' do
    assert_empty offenses(method_of(4, header: "# rubocop:disable Style/Foo -- the API demands it\n"))
  end

  it 'flags each prose line of a header on a method of four lines' do
    assert_equal [1, 2], offense_lines(method_of(4, header: "# The API rejects\n# an empty list.\n"))
  end

  it 'flags a header on a method whose body ends in a long heredoc' do
    source = "# The API rejects an empty list.\ndef run\n  <<~TXT\n    1\n    2\n    3\n  TXT\nend\n"

    assert_equal [1], offense_lines(source)
  end

  it 'flags a header on a method whose body has a block with no parameters' do
    source = "# The API rejects an empty list.\ndef run(&)\n  step1\n  step2\n  step3\n  wrap { call(&) }\nend\n"

    assert_equal [1], offense_lines(source)
  end

  it "flags a header above the method's @rbs block" do
    assert_equal [1], offense_lines(method_of(4, header: "# The API rejects an empty list.\n# @rbs return: void\n"))
  end

  it 'flags a header on a singleton method' do
    assert_equal [1], offense_lines(method_of(4, name: 'self.run'))
  end

  it 'explains what to do instead' do
    assert_equal ['Put the why at the line it explains, not above the method: ' \
                  'rbs-inline copies a header comment into `sig/generated`. ' \
                  "If the comment explains something the code can't show, refactor the code so it's obvious."],
                 offenses(method_of(4)).map(&:message)
  end
end
