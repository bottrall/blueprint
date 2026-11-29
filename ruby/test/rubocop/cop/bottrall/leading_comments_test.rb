# frozen_string_literal: true

require 'test_helper'

describe RuboCop::Cop::Bottrall::LeadingComments do
  def lines_above(source, line)
    processed = RuboCop::ProcessedSource.new(source, RUBY_VERSION.to_f)
    RuboCop::Cop::Bottrall::LeadingComments.of(processed, line).map { |comment| comment.loc.line }
  end

  describe '.of' do
    it 'reads nothing above the first line' do
      assert_empty lines_above("run\n", 1)
    end

    it 'stops at a line with no comment' do
      assert_equal [3], lines_above("# one\n\n# two\nrun\n", 4)
    end

    it 'stops at a comment trailing code' do
      assert_equal [2], lines_above("x = 1 # one\n# two\nrun\n", 3)
    end

    it 'reads the block ending on the line above, nearest first' do
      assert_equal [2, 1], lines_above("# one\n# two\nrun\n", 3)
    end
  end
end
