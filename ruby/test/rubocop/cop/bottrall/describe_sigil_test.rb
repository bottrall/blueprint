# frozen_string_literal: true

require 'test_helper'

describe RuboCop::Cop::Bottrall::DescribeSigil do
  include CopHelper
  include FileTreeHelper

  def cop_class = RuboCop::Cop::Bottrall::DescribeSigil

  def cart
    <<~RUBY
      class Shop::Cart
        def self.empty = new
        def add(item) = item
      end
    RUBY
  end

  def misnamed = "describe '#empty' do; end\n"

  def check(test_source, source: cart, test_path: 'test/shop/cart_test.rb')
    Dir.mktmpdir do |root|
      write(root, 'lib/shop/cart.rb' => source) if source
      [investigate(test_source, path: File.join(root, test_path)), root]
    end
  end

  it 'skips an empty test file' do
    assert_empty problems_for('')
  end

  it 'skips a file outside a test/ directory' do
    assert_empty problems_for(misnamed, test_path: 'shop/cart_test.rb')
  end

  it 'ignores a test file whose source does not exist' do
    assert_empty problems_for(misnamed, source: nil)
  end

  it 'allows a describe for a method the source defines under both sigils' do
    source = "class Shop::Cart\n  def self.add(item) = new.add(item)\n  def add(item) = item\nend\n"

    assert_empty problems_for("describe '#add' do; end\ndescribe '.add' do; end\n", source:)
  end

  it 'allows describes that use the sigil the source gives each method' do
    assert_empty problems_for("describe '.empty' do; end\ndescribe '#add' do; end\n")
  end

  it 'ignores describes that name no method' do
    assert_empty problems_for(<<~RUBY)
      describe Shop::Cart do
        describe 'when empty' do; end
        describe '#missing' do; end
        describe 'add' do; end
      end
    RUBY
  end

  it "flags '#x' for a class method" do
    assert_equal [1], offense_lines_for(misnamed)
  end

  it "flags '.x' for an instance method" do
    assert_equal [2], offense_lines_for("describe '.empty' do; end\ndescribe '.add' do; end\n")
  end

  it 'names the source, the sigil it defines and the describe to write in the message' do
    report, root = check(misnamed)

    assert_equal "#{root}/lib/shop/cart.rb defines '.empty', not '#empty': a `def self.x`, or a `def x` in " \
                 "`class << self` or an `extend self` module, is '.x'; any other `def x` is '#x'. " \
                 "Write describe '.empty'.",
                 report.offenses.first.message
  end

  describe '#external_dependency_checksum' do
    it 'changes when a method of a source moves out of class << self' do
      before, after = checksums(
        { 'test/cart_test.rb' => '', 'lib/cart.rb' => "class << self\n  def add = 0\nend\n" },
        { 'lib/cart.rb' => "def add = 0\n" }
      )

      refute_equal before, after
    end
  end
end
