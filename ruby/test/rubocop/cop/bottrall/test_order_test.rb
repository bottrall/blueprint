# frozen_string_literal: true

require 'test_helper'
require 'fileutils'
require 'tmpdir'

describe RuboCop::Cop::Bottrall::TestOrder do
  include CopHelper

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

  def write(root, files)
    files.each do |path, content|
      FileUtils.mkdir_p(File.dirname(File.join(root, path)))
      File.write(File.join(root, path), content)
    end
  end

  def check(test_source, source: cart, test_path: 'test/shop/cart_test.rb', source_path: 'lib/shop/cart.rb')
    Dir.mktmpdir do |root|
      write(root, source_path => source) if source
      [investigate(test_source, path: File.join(root, test_path)), root]
    end
  end

  def offense_lines_for(...)
    check(...).first.offenses.map(&:line)
  end

  def problems_for(...)
    check(...).first.then { |report| report.offenses + report.errors }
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

  it 'reads an empty source as defining no methods' do
    assert_empty problems_for(out_of_order, source: '')
  end

  it 'ignores a block other than describe that names a method' do
    assert_empty problems_for("describe '#total' do; end\nit '#add' do; end\n")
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

  it 'maps a test in a gem subdirectory to that gem lib' do
    assert_equal [2],
                 offense_lines_for(
                   out_of_order,
                   test_path: 'skyward-orm/test/shop/cart_test.rb',
                   source_path: 'skyward-orm/lib/shop/cart.rb'
                 )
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

  it 'reads a def inside class << self as a class method' do
    source = "class Shop::Cart\n  class << self\n    def build = new\n  end\n\n  def add(item) = item\nend\n"

    assert_equal [2], offense_lines_for(<<~RUBY, source:)
      describe '#add' do; end
      describe '.build' do; end
    RUBY
  end

  it 'reads a def in a module that extends self as a module method' do
    source = "module Shop::Tax\n  extend self\n\n  def rate = 0\n  def apply(total) = total\nend\n"

    assert_equal [2], offense_lines_for(<<~RUBY, source:)
      describe '.apply' do; end
      describe '.rate' do; end
    RUBY
  end

  it 'reads a def in a class inside an extend self module as an instance method' do
    source = "module Shop\n  extend self\n\n  class Cart\n    def add = 0\n  end\n\n  def total = 0\nend\n"

    assert_equal [2], offense_lines_for(<<~RUBY, source:)
      describe '.total' do; end
      describe '#add' do; end
    RUBY
  end

  it 'reads a top-level def as an instance method' do
    assert_equal [2], offense_lines_for(out_of_order, source: "def add = 0\ndef total = 0\n")
  end

  it 'ranks a method defined twice by its first definition' do
    source = "class Shop::Cart\n  def add = 0\n  def total = 0\n  def add(item) = item\nend\n"

    assert_empty offense_lines_for("describe '#add' do; end\ndescribe '#total' do; end\n", source:)
  end

  it 'names the first earlier describe for a later method and the source in the message' do
    test_source = "describe '#total' do; end\ndescribe '#add' do; end\ndescribe '.empty' do; end\n"

    report, root = check(test_source)

    assert_equal "describe '.empty' comes after '#total', but #{root}/lib/shop/cart.rb defines .empty first. " \
                 "Move it above '#total'.",
                 report.offenses.last.message
  end

  describe '#external_dependency_checksum' do
    def checksum(root, exclude)
      config = RuboCop::Config.new(
        {
          'AllCops' => {
            'TargetRubyVersion' => RUBY_VERSION.to_f,
            'Exclude' => exclude.map { |pattern| File.join(root, pattern) }
          }
        },
        File.join(root, '.rubocop.yml')
      )
      cop_class.new(config).external_dependency_checksum
    end

    def checksums(files, changes, exclude: [])
      Dir.mktmpdir do |root|
        write(root, files)
        before = checksum(root, exclude)
        write(root, changes)
        [before, checksum(root, exclude)]
      end
    end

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
