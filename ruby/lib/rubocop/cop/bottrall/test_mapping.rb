# frozen_string_literal: true

module RuboCop::Cop::Bottrall::TestMapping
  extend self
  extend RuboCop::AST::NodePattern::Macros

  def_node_matcher :described_name, '(block (send nil? :describe (str $_) ...) ...)'

  def_node_matcher :extends_self?, '(module _ (begin <(send nil? :extend (self)) ...>))'

  # @rbs root: String
  # @rbs return: Array[String]
  def test_files(root)
    Dir.glob('**/test/**/*_test.rb', base: root).map { |path| File.join(root, path) }
  end

  # @rbs test: String
  # @rbs return: String?
  def source_path(test)
    # The Ruby starter's test/support/test_order.rb maps a test to its source the same way: keep the two in step.
    match = %r{\A(?<root>.*/)?test/(?<path>.+)_test\.rb\z}.match(test)
    "#{match[:root]}lib/#{match[:path]}.rb" if match
  end

  # @rbs source: String
  # @rbs return: String?
  def test_path(source)
    match = %r{\A(?<root>.*/)?lib/(?<path>.+)\.rb\z}.match(source)
    "#{match[:root]}test/#{match[:path]}_test.rb" if match
  end

  # @rbs source: String
  # @rbs config: RuboCop::Config
  # @rbs return: Array[String]
  def method_names(source, config)
    ast = RuboCop::ProcessedSource.from_file(
      source,
      config.target_ruby_version,
      parser_engine: config.parser_engine
    ).ast
    return [] unless ast

    ast.each_node(:def, :defs).map { |node| method_name(node) }.uniq
  end

  # @rbs ast: RuboCop::AST::Node
  # @rbs return: Array[[RuboCop::AST::BlockNode, String]]
  def describes(ast)
    ast.each_node(:block).filter_map { |node| described_name(node)&.then { |name| [node, name] } }
  end

  # @rbs config: RuboCop::Config
  # @rbs return: String
  def method_names_checksum(config)
    Digest::SHA1.hexdigest(
      test_files(config.base_dir_for_path_parameters)
        .reject { |path| config.file_to_exclude?(path) }
        .filter_map { |path| source_path(path) }
        .filter_map { |path| "#{path}\0#{method_names(path, config).join("\0")}" if File.exist?(path) }
        .join("\0")
    )
  end

  private

  # @rbs node: RuboCop::AST::DefNode
  # @rbs return: String
  def method_name(node)
    scope = node.each_ancestor(:class, :module, :sclass).first
    singleton = node.defs_type? || scope&.sclass_type? || extends_self?(scope)
    "#{singleton ? '.' : '#'}#{node.method_name}"
  end
end
