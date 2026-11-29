# frozen_string_literal: true

class RuboCop::Cop::Bottrall::DescribeSigil < RuboCop::Cop::Base
  MSG = "%<source>s defines '%<defined>s', not '%<name>s': a `def self.x`, or a `def x` in `class << self` or an " \
        "`extend self` module, is '.x'; any other `def x` is '#x'. Write describe '%<defined>s'."

  # @rbs return: void
  def on_new_investigation
    ast = processed_source.ast
    source = RuboCop::Cop::Bottrall::TestMapping.source_path(processed_source.file_path)
    return unless ast && source && File.exist?(source)

    names = RuboCop::Cop::Bottrall::TestMapping.method_names(source, config)
    misnamed(ast, names).each do |node, name, defined|
      add_offense(node.send_node.first_argument, message: message(name, defined, source))
    end
  end

  # @rbs return: String
  def external_dependency_checksum
    RuboCop::Cop::Bottrall::TestMapping.method_names_checksum(config)
  end

  private

  # @rbs ast: RuboCop::AST::Node
  # @rbs names: Array[String]
  # @rbs return: Array[[RuboCop::AST::BlockNode, String, String]]
  def misnamed(ast, names)
    RuboCop::Cop::Bottrall::TestMapping.describes(ast).filter_map do |node, name|
      defined = name.sub(/\A[.#]/, '.' => '#', '#' => '.')
      [node, name, defined] if names.include?(defined) && !names.include?(name)
    end
  end

  # @rbs name: String
  # @rbs defined: String
  # @rbs source: String
  # @rbs return: String
  def message(name, defined, source)
    format(MSG, name:, defined:, source: RuboCop::PathUtil.smart_path(source))
  end
end
