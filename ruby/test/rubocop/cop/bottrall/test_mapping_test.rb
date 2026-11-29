# frozen_string_literal: true

require 'test_helper'
require 'tmpdir'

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
end
