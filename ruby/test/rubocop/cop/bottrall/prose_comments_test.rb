# frozen_string_literal: true

require 'test_helper'

describe RuboCop::Cop::Bottrall::ProseComments do
  def prose_lines(source)
    comments = RuboCop::ProcessedSource.new(source, RUBY_VERSION.to_f).comments
    RuboCop::Cop::Bottrall::ProseComments.of(comments).map { |comment| comment.loc.line }
  end

  describe '.of' do
    it 'keeps an indented line that code separates from an annotation' do
      assert_equal [3], prose_lines("# @rbs value: String\nrun(value)\n#   indented\n")
    end

    it 'drops a line continuing an @rbs annotation' do
      assert_empty prose_lines("# @rbs value: String\n#   | Integer\nrun(value)\n")
    end

    it 'drops an @rbs! body' do
      assert_empty prose_lines("# @rbs!\n#   type name = String\n#   type age = Integer\n")
    end

    it 'drops an @rbs! body with a blank line in it' do
      assert_empty prose_lines("# @rbs!\n#   type name = String\n#\n#   type age = Integer\n")
    end

    it 'drops the indented lines continuing an rbs-inline method type' do
      assert_empty prose_lines("#: (\n#    String\n#  ) -> void\ndef run(value) = value\n")
    end

    it 'keeps an indented line under a prose line' do
      assert_equal [1, 2], prose_lines("# Steps:\n#   first the header\n")
    end

    it 'drops a Steep annotation' do
      assert_empty prose_lines("# @dynamic name\nattr_reader :name\n")
    end

    it 'drops an rbs-inline type annotation' do
      assert_empty prose_lines("NAME = 'x' #: String\n")
    end

    it 'drops an rbs-inline type application' do
      assert_empty prose_lines("list = build #[String]\n")
    end

    it 'drops an rbs-inline continuation line' do
      assert_empty prose_lines("#: (\n#|   Integer\n#| ) -> void\n")
    end

    it 'drops a shebang' do
      assert_empty prose_lines("#!/usr/bin/env ruby\n")
    end

    it 'drops a rubocop directive' do
      assert_empty prose_lines("run # rubocop:disable Style/Foo -- the API demands it\n")
    end

    it 'drops a steep directive' do
      assert_empty prose_lines("run # steep:ignore\n")
    end

    it 'drops a :nocov: directive' do
      assert_empty prose_lines("# :nocov:\n")
    end

    it 'drops an empty comment' do
      assert_empty prose_lines("#\n")
    end

    it 'drops a magic comment' do
      assert_empty prose_lines("# rbs_inline: enabled\n")
    end

    it 'keeps a prose comment' do
      assert_equal [1], prose_lines("# The API rejects an empty list.\n")
    end
  end
end
