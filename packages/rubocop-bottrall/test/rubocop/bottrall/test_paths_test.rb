# frozen_string_literal: true

require 'test_helper'
require 'rbconfig'

describe RuboCop::Bottrall::TestPaths do
  def paths = RuboCop::Bottrall::TestPaths

  it "loads without RuboCop, because the Ruby reference's test-order report requires it in every test run" do
    script = "require 'rubocop/bottrall/test_paths'; print defined?(RuboCop::Cop).inspect"
    lib = File.expand_path('../../../lib', __dir__)

    assert_equal 'nil', IO.popen([RbConfig.ruby, '-I', lib, '-e', script], err: %i[child out], &:read)
  end

  describe '.source_path' do
    it 'returns nil for a file outside a test/ directory' do
      assert_nil paths.source_path('shop/cart_test.rb')
    end

    it 'returns nil for a file in test/ that is not a test' do
      assert_nil paths.source_path('test/test_helper.rb')
    end

    it 'maps a test to the source in the lib/ beside its test/' do
      assert_equal 'lib/shop/cart.rb', paths.source_path('test/shop/cart_test.rb')
    end

    it 'maps a test in a gem subdirectory to that gem lib' do
      assert_equal 'skyward-orm/lib/shop/cart.rb', paths.source_path('skyward-orm/test/shop/cart_test.rb')
    end
  end

  describe '.test_path' do
    it 'returns nil for a file outside a lib/ directory' do
      assert_nil paths.test_path('app/shop/cart.rb')
    end

    it 'maps a source to the test in the test/ beside its lib/' do
      assert_equal 'test/shop/cart_test.rb', paths.test_path('lib/shop/cart.rb')
    end

    it 'maps a source in a gem subdirectory to that gem test' do
      assert_equal 'skyward-orm/test/shop/cart_test.rb', paths.test_path('skyward-orm/lib/shop/cart.rb')
    end
  end
end
