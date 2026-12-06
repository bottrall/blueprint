# frozen_string_literal: true

require 'test_helper'
require 'tmpdir'
require_relative '../../../../../templates/ruby/test/support/test_order'

describe RuboCop::Cop::Bottrall::TestMapping do
  include FileTreeHelper

  def mapping = RuboCop::Cop::Bottrall::TestMapping

  describe '.test_files' do
    it 'lists the test files under every test/ directory below the root' do
      Dir.mktmpdir do |root|
        write(
          root,
          'test/cart_test.rb' => '',
          'skyward-orm/test/shop/order_test.rb' => '',
          'test/test_helper.rb' => '',
          'lib/cart.rb' => ''
        )

        assert_equal ["#{root}/skyward-orm/test/shop/order_test.rb", "#{root}/test/cart_test.rb"],
                     mapping.test_files(root).sort
      end
    end
  end

  describe '.source_path' do
    it 'returns nil for a file outside a test/ directory' do
      assert_nil mapping.source_path('shop/cart_test.rb')
    end

    it 'returns nil for a file in test/ that is not a test' do
      assert_nil mapping.source_path('test/test_helper.rb')
    end

    it 'maps a test to the source in the lib/ beside its test/' do
      assert_equal 'lib/shop/cart.rb', mapping.source_path('test/shop/cart_test.rb')
    end

    it 'maps a test in a gem subdirectory to that gem lib' do
      assert_equal 'skyward-orm/lib/shop/cart.rb', mapping.source_path('skyward-orm/test/shop/cart_test.rb')
    end

    it "reads a test path as the Ruby starter's TestOrder report does, so both map a test to the same source" do
      assert_equal TestOrder::TEST_FILE, mapping::TEST_FILE
    end
  end

  describe '.test_path' do
    it 'returns nil for a file outside a lib/ directory' do
      assert_nil mapping.test_path('app/shop/cart.rb')
    end

    it 'maps a source to the test in the test/ beside its lib/' do
      assert_equal 'test/shop/cart_test.rb', mapping.test_path('lib/shop/cart.rb')
    end

    it 'maps a source in a gem subdirectory to that gem test' do
      assert_equal 'skyward-orm/test/shop/cart_test.rb', mapping.test_path('skyward-orm/lib/shop/cart.rb')
    end
  end

  describe '.method_names' do
    def method_names(source)
      Dir.mktmpdir do |root|
        write(root, 'lib/cart.rb' => source)
        mapping.method_names(File.join(root, 'lib/cart.rb'), root_config(root))
      end
    end

    it 'reads an empty source as defining no methods' do
      assert_empty method_names('')
    end

    it 'names a def in a class as an instance method' do
      assert_equal ['#add'], method_names("class Cart\n  def add = 0\nend\n")
    end

    it 'names a def self. method as a class method' do
      assert_equal ['.empty'], method_names("class Cart\n  def self.empty = new\nend\n")
    end

    it 'names a def inside class << self as a class method' do
      assert_equal ['.build'], method_names("class Cart\n  class << self\n    def build = new\n  end\nend\n")
    end

    it 'names a def in a module that extends self as a module method' do
      assert_equal ['.rate'], method_names("module Tax\n  extend self\n\n  def rate = 0\nend\n")
    end

    it 'names a def in a class inside an extend self module as an instance method' do
      source = "module Shop\n  extend self\n\n  class Cart\n    def add = 0\n  end\n\n  def total = 0\nend\n"

      assert_equal ['#add', '.total'], method_names(source)
    end

    it 'names a top-level def as an instance method' do
      assert_equal ['#add'], method_names('def add = 0')
    end

    it 'lists a method defined twice once, at its first definition' do
      assert_equal ['#add', '#total'], method_names("def add = 0\ndef total = 0\ndef add(item) = item\n")
    end
  end

  describe '.describes' do
    def described_names(source)
      mapping.describes(RuboCop::ProcessedSource.new(source, RUBY_VERSION.to_f).ast).map(&:last)
    end

    it 'ignores a block other than describe' do
      assert_empty described_names("it '#add' do; end\n")
    end

    it 'ignores a describe of a constant' do
      assert_empty described_names("describe Cart do; end\n")
    end

    it 'lists the name of every describe, nested ones included, in source order' do
      source = "describe '#add' do\n  describe 'when empty' do; end\nend\ndescribe '#total' do; end\n"

      assert_equal ['#add', 'when empty', '#total'], described_names(source)
    end
  end

  describe '.method_names_checksum' do
    def checksum(root, **) = mapping.method_names_checksum(root_config(root, **))

    it 'ignores the source of a test file RuboCop excludes' do
      before, after = checksums(
        { 'vendor/bundle/cart/test/cart_test.rb' => '', 'vendor/bundle/cart/lib/cart.rb' => 'def add = 0' },
        { 'vendor/bundle/cart/lib/cart.rb' => 'def total = 0' },
        exclude: ['vendor/**/*']
      )

      assert_equal before, after
    end

    it 'ignores a test file whose source does not exist' do
      before, after = checksums({}, { 'test/shop/cart_test.rb' => '' })

      assert_equal before, after
    end

    it 'changes when the source of a test file changes' do
      before, after = checksums(
        { 'skyward-orm/test/shop/cart_test.rb' => '', 'skyward-orm/lib/shop/cart.rb' => 'def add = 0' },
        { 'skyward-orm/lib/shop/cart.rb' => 'def total = 0' }
      )

      refute_equal before, after
    end

    it 'changes when a method of a source moves out of class << self' do
      before, after = checksums(
        { 'test/cart_test.rb' => '', 'lib/cart.rb' => "class << self\n  def add = 0\n  def total = 0\nend\n" },
        { 'lib/cart.rb' => "class << self\n  def add = 0\nend\ndef total = 0\n" }
      )

      refute_equal before, after
    end

    it 'stays the same when a source changes without changing its methods' do
      before, after = checksums(
        { 'test/cart_test.rb' => '', 'lib/cart.rb' => 'def add = 0' },
        { 'lib/cart.rb' => "# Sums the cart.\ndef add = 1\n" }
      )

      assert_equal before, after
    end
  end
end
