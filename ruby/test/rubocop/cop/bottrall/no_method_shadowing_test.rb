# frozen_string_literal: true

require 'test_helper'

describe RuboCop::Cop::Bottrall::NoMethodShadowing do
  include CopHelper

  def cop_class = RuboCop::Cop::Bottrall::NoMethodShadowing

  describe 'variables' do
    let(:shadowing) { "class Greeter\n  def name = 'a'\n  def greet(name) = name\nend\n" }

    it 'allows a variable outside any class or module' do
      assert_empty offenses("def name = 'a'\nname = name()\n")
    end

    it 'allows a variable in a nested class named after a method of the outer class' do
      source = "class Greeter\n  def name = 'a'\n  class Name\n    def greet(name) = name\n  end\nend\n"

      assert_empty offenses(source)
    end

    it 'allows a variable in a block-built class named after a method of the outer class' do
      source = "class Greeter\n  def name = 'a'\n  Point = Data.define(:x) do\n    def greet(name) = name\n  end\nend\n"

      assert_empty offenses(source)
    end

    it 'allows a variable no method is named after' do
      assert_empty offenses("class Greeter\n  def name = 'a'\n  def greet(person) = person\nend\n")
    end

    it 'flags a variable in a class body' do
      assert_equal [3], offense_lines("class Greeter\n  def self.name = 'a'\n  name = 'b'\nend\n")
    end

    {
      'a local variable' => "def greet = (name = 'b')",
      'a positional argument' => 'def greet(name) = name',
      'an optional argument' => "def greet(name = 'b') = name",
      'a rest argument' => 'def greet(*name) = name',
      'a keyword argument' => 'def greet(name:) = name',
      'an optional keyword argument' => "def greet(name: 'b') = name",
      'a keyword rest argument' => 'def greet(**name) = name',
      'a block argument' => 'def greet(&name) = name',
      'a block parameter' => 'def greet = %w[b].map { |name| name }',
      'a block-local variable' => 'def greet = %w[b].map { |person; name| person }',
      'a multiple assignment' => 'def greet = (name, = %w[b])',
      'an operator assignment' => "def greet = (name ||= 'b')",
      'a regexp named capture' => "def greet = /(?<name>b)/ =~ 'b'",
      'a pattern-matching variable' => "def greet = ({a: 'b'} in {a: name})"
    }.each do |kind, method|
      it "flags #{kind}" do
        assert_equal [3], offense_lines("class Greeter\n  def name = 'a'\n  #{method}\nend\n")
      end
    end

    it 'flags a variable once however often it is assigned' do
      source = "class Greeter\n  def name = 'a'\n  def greet\n    name = 'b'\n    name = 'c'\n  end\nend\n"

      assert_equal [4], offense_lines(source)
    end

    it "flags the variable's name" do
      assert_equal 12, offenses(shadowing).first.column
    end

    it 'flags the whole match for a regexp named capture' do
      source = "class Greeter\n  def name = 'a'\n  def greet = /(?<name>b)/ =~ 'b'\nend\n"

      assert_equal 14, offenses(source).first.column
    end

    it 'says what to do instead' do
      expected = '`name` shadows the method of the same name in the enclosing class or module: ' \
                 'call the method instead, or name the variable for how its value differs.'

      assert_equal expected, offenses(shadowing).first.message
    end
  end

  describe 'methods' do
    it 'allows a variable named after a method of a nested class' do
      source = "class Greeter\n  class Name\n    def name = 'a'\n  end\n  def greet(name) = name\nend\n"

      assert_empty offenses(source)
    end

    it 'allows a variable named after a method of a nested singleton class' do
      source = "class Greeter\n  class << self\n    def name = 'a'\n  end\n  def greet(name) = name\nend\n"

      assert_empty offenses(source)
    end

    it 'allows a variable named after a method of a block-built class' do
      source = "module Greeter\n  Fake = Class.new do\n    def name = 'a'\n  end\n  def greet(name) = name\nend\n"

      assert_empty offenses(source)
    end

    it 'flags a variable named after a method of a module' do
      assert_equal [3], offense_lines("module Greeter\n  def name = 'a'\n  def greet(name) = name\nend\n")
    end

    it 'flags a variable named after a singleton method' do
      assert_equal [3], offense_lines("class Greeter\n  def self.name = 'a'\n  def greet(name) = name\nend\n")
    end

    it 'flags a variable named after a method defined later in the body' do
      assert_equal [2], offense_lines("class Greeter\n  def greet(name) = name\n  def name = 'a'\nend\n")
    end
  end
end
