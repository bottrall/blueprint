# frozen_string_literal: true

require_relative 'namespace'

module RuboCop::Bottrall::TestPaths
  extend self

  # @rbs test: String
  # @rbs return: String?
  def source_path(test)
    match = %r{\A(?<root>.*/)?test/(?<path>.+)_test\.rb\z}.match(test)
    "#{match[:root]}lib/#{match[:path]}.rb" if match
  end

  # @rbs source: String
  # @rbs return: String?
  def test_path(source)
    match = %r{\A(?<root>.*/)?lib/(?<path>.+)\.rb\z}.match(source)
    "#{match[:root]}test/#{match[:path]}_test.rb" if match
  end
end
