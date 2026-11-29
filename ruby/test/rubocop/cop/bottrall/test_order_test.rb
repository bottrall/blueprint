# frozen_string_literal: true

require 'test_helper'

describe RuboCop::Cop::Bottrall::TestOrder do
  include CopHelper
  include FileTreeHelper

  def cop_class = RuboCop::Cop::Bottrall::TestOrder

  def cart
    <<~RUBY
      class Shop::Cart
        def self.empty = new
        def add(item) = item
        def total = 0
      end
    RUBY
  end

  def out_of_order = "describe '#total' do; end\ndescribe '#add' do; end\n"

  def check(test_source, source: cart, test_path: 'test/shop/cart_test.rb', source_path: 'lib/shop/cart.rb')
    Dir.mktmpdir do |root|
      write(root, source_path => source) if source
      [investigate(test_source, path: File.join(root, test_path)), root]
    end
  end

  it 'skips an empty test file' do
    assert_empty problems_for('')
  end

  it 'skips a file outside a test/ directory' do
    assert_empty problems_for(out_of_order, test_path: 'shop/cart_test.rb')
  end

  it 'ignores a test file whose source does not exist' do
    assert_empty problems_for(out_of_order, source: nil)
  end

  it 'ignores describes that name no method' do
    assert_empty problems_for(<<~RUBY)
      describe Shop::Cart do
        describe '#add' do
          describe 'when empty' do; end
        end
        describe '#missing' do; end
        describe '#total' do; end
      end
    RUBY
  end

  it 'flags a describe for an instance method placed after a later one' do
    assert_equal [2], offense_lines_for(out_of_order)
  end

  it 'allows describes in the order the source defines their methods' do
    assert_empty offense_lines_for(<<~RUBY)
      describe '.empty' do; end
      describe '#add' do; end
      describe '#total' do; end
    RUBY
  end

  it 'reads a def self. method as a class method' do
    assert_equal [2], offense_lines_for(<<~RUBY)
      describe '#add' do; end
      describe '.empty' do; end
    RUBY
  end

  it 'names the first earlier describe for a later method and the source in the message' do
    test_source = "describe '#total' do; end\ndescribe '#add' do; end\ndescribe '.empty' do; end\n"

    report, root = check(test_source)

    assert_equal "describe '.empty' comes after '#total', but #{root}/lib/shop/cart.rb defines .empty first. " \
                 "Move it above '#total'.",
                 report.offenses.last.message
  end

  describe '#external_dependency_checksum' do
    it 'changes when the source of a test file changes' do
      before, after = checksums(
        { 'skyward-orm/test/shop/cart_test.rb' => '', 'skyward-orm/lib/shop/cart.rb' => 'def add = 0' },
        { 'skyward-orm/lib/shop/cart.rb' => 'def total = 0' }
      )

      refute_equal before, after
    end
  end
end
