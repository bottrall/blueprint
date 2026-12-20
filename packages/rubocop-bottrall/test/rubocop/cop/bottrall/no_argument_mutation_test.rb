# frozen_string_literal: true

require 'test_helper'

describe RuboCop::Cop::Bottrall::NoArgumentMutation do
  include CopHelper

  def cop_class = RuboCop::Cop::Bottrall::NoArgumentMutation

  describe 'parameters' do
    it 'flags a positional parameter' do
      assert_equal [1], offense_lines("def add(items, item) = items << item\n")
    end

    it 'flags an optional parameter' do
      assert_equal [1], offense_lines("def add(item, items = []) = items.push(item)\n")
    end

    it 'flags a keyword parameter' do
      assert_equal [1], offense_lines("def add(item, items:) = items.push(item)\n")
    end

    it 'flags an optional keyword parameter' do
      assert_equal [1], offense_lines("def add(item, items: []) = items.push(item)\n")
    end

    it 'flags a parameter of a singleton method' do
      assert_equal [1], offense_lines("def self.add(items, item) = items << item\n")
    end

    it 'allows a rest parameter' do
      assert_empty offenses("def add(item, *items) = items << item\n")
    end

    it 'allows a keyword rest parameter' do
      assert_empty offenses("def tag(**options) = options.merge!(tagged: true)\n")
    end

    it 'allows a block parameter' do
      assert_empty offenses("each { |items| items << 1 }\n")
    end
  end

  describe 'references' do
    it 'flags a mutation inside a block' do
      assert_equal [2], offense_lines("def add(items, more)\n  more.each { |item| items << item }\nend\n")
    end

    it 'allows a block parameter shadowing the parameter' do
      assert_empty offenses("def add(items, more)\n  more.each { |items| items << 1 }\nend\n")
    end

    it 'allows mutating what a zero-arity super returns' do
      assert_empty offenses("def add(items) = super << 1\n")
    end

    it 'flags a mutation before the parameter is reassigned' do
      assert_equal [2], offense_lines("def add(items, item)\n  items << item\n  items = []\nend\n")
    end

    it 'allows a mutation after the parameter is reassigned' do
      assert_empty offenses("def add(items, item)\n  items = items.dup\n  items << item\nend\n")
    end

    it 'allows a mutation a conditional reassignment may reach' do
      assert_empty offenses("def add(items, item)\n  items = items.dup if item\n  items << item\nend\n")
    end

    it 'allows a mutation in a block after the parameter is reassigned' do
      source = "def add(items, more)\n  items = items.dup\n  more.each { |item| items << item }\nend\n"

      assert_empty offenses(source)
    end
  end

  describe 'calls' do
    it 'allows passing a parameter to a mutating call' do
      assert_empty offenses("def add(item) = @items << item\n")
    end

    it 'allows mutating a copy' do
      assert_empty offenses("def add(items, item) = items.dup << item\n")
    end

    it 'flags a safe-navigation call' do
      assert_equal [1], offense_lines("def add(items) = items&.push(1)\n")
    end

    it 'flags the mutating call' do
      assert_equal 17, offenses("def add(items) = items.push(1)\n").first.column
    end

    %w[
      items<<1 items[0]=1 items.append(1) items.clear items.concat([1]) items.delete(1) items.fill(0) items.freeze
      items.insert(0,1) items.pop items.prepend(1) items.push(1) items.replace([]) items.shift items.unshift(1)
    ].each do |call|
      it "flags #{call}" do
        assert_equal [1], offense_lines("def change(items) = #{call}\n")
      end
    end

    it 'allows update, which RBS members and other APIs define to return a copy' do
      assert_empty offenses("def rename(member) = member.update(name: :call)\n")
    end

    it 'flags freezing a parameter into an instance variable' do
      assert_equal [2], offense_lines("def initialize(items)\n  @items = items.freeze\nend\n")
    end

    %w[items.merge!(a:1) items.sort! items.map!(&:to_s)].each do |call|
      it "flags #{call}" do
        assert_equal [1], offense_lines("def change(items) = #{call}\n")
      end
    end

    it 'allows negating a parameter' do
      assert_empty offenses("def missing?(item) = !item\n")
    end

    it 'allows a non-mutating call' do
      assert_empty offenses("def add(items, item) = items + [item]\n")
    end

    %w[items[0]||=1 items[0]&&=1 items[0]+=1].each do |assignment|
      it "flags #{assignment}" do
        assert_equal [1], offense_lines("def change(items) = #{assignment}\n")
      end
    end

    it 'allows reading an index' do
      assert_empty offenses("def first(items) = items[0]\n")
    end

    it 'allows assigning an index read with an operator' do
      assert_empty offenses("def first(items)\n  first ||= items[0]\nend\n")
    end
  end
end
