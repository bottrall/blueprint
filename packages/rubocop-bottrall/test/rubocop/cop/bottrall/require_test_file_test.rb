# frozen_string_literal: true

require 'test_helper'

describe RuboCop::Cop::Bottrall::RequireTestFile do
  include CopHelper
  include FileTreeHelper

  def cop_class = RuboCop::Cop::Bottrall::RequireTestFile

  def cart = "class Shop::Cart\n  def total = 0\nend\n"

  def check(source, path: 'lib/shop/cart.rb', files: {}, project: '')
    Dir.mktmpdir do |root|
      write(root, files)
      report = investigate(
        source,
        path: File.join(root, project, path),
        loaded_path: File.join(root, project, '.rubocop.yml')
      )
      [report, root]
    end
  end

  it 'skips an empty file' do
    assert_empty problems_for('')
  end

  it 'skips a file outside a lib/ directory' do
    assert_empty problems_for(cart, path: 'app/shop/cart.rb')
  end

  it 'skips a file in a lib/ inside a test/ directory' do
    assert_empty problems_for(cart, path: 'test/fixtures/shop/lib/shop/cart.rb')
  end

  it "skips a file in a lib/ inside a nested package's test/ directory" do
    assert_empty problems_for(cart, path: 'skyward-orm/test/fixtures/shop/lib/shop/cart.rb')
  end

  it 'flags a file in a test/ directory inside lib/' do
    assert_equal [1], offense_lines_for(cart, path: 'lib/shop/test/cart.rb')
  end

  it 'flags a file in the lib/ of a project that sits inside a test/ directory' do
    assert_equal [1], offense_lines_for(cart, project: 'test/shop')
  end

  it 'exempts a file that only holds constants' do
    assert_empty problems_for("module Shop\n  RATE = 0.2\n  NAMES = %w[cart order].freeze\nend\n")
  end

  it 'exempts a file that only holds Data.define records' do
    assert_empty problems_for(<<~RUBY)
      module Shop
        Item = Data.define(
          :name, #: String
          :price #: Integer
        )
      end
    RUBY
  end

  it 'exempts a file that only declares modules and classes' do
    assert_empty problems_for("module Shop\n  class Error < StandardError; end\nend\nrequire_relative 'shop/cart'\n")
  end

  it 'allows a file whose test exists' do
    assert_empty offense_lines_for(cart, files: { 'test/shop/cart_test.rb' => '' })
  end

  it 'flags a file that defines an instance method and has no test' do
    assert_equal [1], offense_lines_for(cart)
  end

  it 'flags a file that defines only a class method and has no test' do
    assert_equal [1], offense_lines_for("class Shop::Cart\n  def self.empty = new\nend\n")
  end

  it 'names the test file to add in the message' do
    report, root = check(cart)

    assert_equal "This file defines methods but has no test — add `#{root}/test/shop/cart_test.rb`.",
                 report.offenses.first.message
  end

  describe '#external_dependency_checksum' do
    it 'changes when a test file is added' do
      before, after = checksums({}, { 'skyward-orm/test/cart_test.rb' => '' })

      refute_equal before, after
    end

    it 'stays the same when a test file changes' do
      before, after = checksums({ 'test/cart_test.rb' => '' }, { 'test/cart_test.rb' => "it 'adds' do; end\n" })

      assert_equal before, after
    end
  end
end
