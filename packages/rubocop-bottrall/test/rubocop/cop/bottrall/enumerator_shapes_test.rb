# frozen_string_literal: true

require 'test_helper'

describe RuboCop::Cop::Bottrall::EnumeratorShapes do
  include CopHelper

  def cop_class = RuboCop::Cop::Bottrall::EnumeratorShapes

  describe 'indexed map' do
    it 'allows a lazy chain' do
      assert_empty offenses("items.lazy.each_with_index.map { |item, index| item * index }\n")
    end

    it 'allows mapping over another enumerator' do
      assert_empty offenses("items.each_slice(2).map { |pair| pair }\n")
    end

    it 'allows mapping over each without an index' do
      assert_empty offenses("items.each.map { |item| item }\n")
    end

    it 'flags each_with_index.map' do
      assert_equal [1], offense_lines("items.each_with_index.map { |item, index| item * index }\n")
    end

    it 'flags each.with_index.map' do
      assert_equal [1], offense_lines("items.each.with_index.map { |item, index| item * index }\n")
    end

    it 'flags each.with_index with an offset' do
      assert_equal [1], offense_lines("items.each.with_index(1).map { |item, index| item * index }\n")
    end

    it 'flags an implicit receiver' do
      assert_equal [1], offense_lines("each_with_index.map { |item, index| item * index }\n")
    end

    it 'flags from each to the end of the map call' do
      assert_equal 'each.with_index(1).map(&:to_s)',
                   offenses("items.each.with_index(1).map(&:to_s)\n").first.location.source
    end

    it 'corrects each_with_index.map' do
      assert_equal "items.map.with_index { |item, index| item * index }\n",
                   autocorrect("items.each_with_index.map { |item, index| item * index }\n")
    end

    it 'corrects each.with_index with an offset' do
      assert_equal "items.map.with_index(1) { _1 * _2 }\n", autocorrect("items.each.with_index(1).map { _1 * _2 }\n")
    end

    it 'corrects a block argument' do
      assert_equal "items.map.with_index(&format)\n", autocorrect("items.each_with_index.map(&format)\n")
    end

    it 'corrects a block argument with an offset' do
      assert_equal "items.map.with_index(1, &format)\n", autocorrect("items.each.with_index(1).map(&format)\n")
    end

    it 'corrects a safe-navigation chain' do
      assert_equal "items&.map.with_index { |item, index| item * index }\n",
                   autocorrect("items&.each_with_index&.map { |item, index| item * index }\n")
    end

    it 'leaves a chain with a comment inside uncorrected' do
      source = "items\n  .each_with_index # keep\n  .map { |item, index| item * index }\n"

      assert_equal source, autocorrect(source)
    end

    it 'corrects a chain split across lines' do
      assert_equal "items\n  .map.with_index { |item, index| item * index }\n",
                   autocorrect("items\n  .each_with_index\n  .map { |item, index| item * index }\n")
    end
  end

  describe 'compact' do
    it 'allows compacting a variable' do
      assert_empty offenses("items.compact\n")
    end

    it 'allows compacting two elements' do
      assert_empty offenses("[item, other].compact\n")
    end

    it 'allows compacting a splat' do
      assert_empty offenses("[*items].compact\n")
    end

    it 'flags compacting one element' do
      assert_equal [1], offense_lines("[(item unless skip)].compact\n")
    end
  end

  describe 'splats' do
    it 'allows splats without brackets' do
      assert_empty offenses("begin\nrescue *ERRORS, *OTHERS\nend\n")
    end

    it 'allows a single splat' do
      assert_empty offenses("[*items]\n")
    end

    it 'allows a splat beside an element' do
      assert_empty offenses("[*items, item]\n")
    end

    it 'allows splatting an array literal' do
      assert_empty offenses("[*[1], *items]\n")
    end

    it 'allows splatting a range' do
      assert_empty offenses("[*items, *1..2]\n")
    end

    it 'allows splatting a parenthesised range' do
      assert_empty offenses("[*(1..2), *items]\n")
    end

    it 'allows splatting an if modifier' do
      assert_empty offenses("[*(item if keep), *others]\n")
    end

    it 'allows splatting an unless modifier' do
      assert_empty offenses("[*items, *(item unless skip)]\n")
    end

    it 'allows splatting a ternary' do
      assert_empty offenses("[*(keep ? item : nil), *others]\n")
    end

    it 'flags splatting two arrays' do
      assert_equal [1], offense_lines("[*items, *others]\n")
    end

    it 'flags splatting more than two arrays' do
      assert_equal [1], offense_lines("[*items, *others, *more]\n")
    end

    it 'flags splatting a parenthesised call' do
      assert_equal [1], offense_lines("[*(items || []), *others]\n")
    end
  end
end
