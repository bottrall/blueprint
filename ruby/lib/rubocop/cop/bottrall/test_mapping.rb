# frozen_string_literal: true

module RuboCop::Cop::Bottrall::TestMapping
  extend self

  def test_files(root)
    Dir.glob('**/test/**/*_test.rb', base: root).map { |path| File.join(root, path) }
  end

  def source_path(test)
    match = %r{\A(?<root>.*/)?test/(?<path>.+)_test\.rb\z}.match(test)
    "#{match[:root]}lib/#{match[:path]}.rb" if match
  end

  def test_path(source)
    match = %r{\A(?<root>.*/)?lib/(?<path>.+)\.rb\z}.match(source)
    "#{match[:root]}test/#{match[:path]}_test.rb" if match
  end
end
