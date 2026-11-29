# frozen_string_literal: true

class RuboCop::Cop::Bottrall::TestOrder < RuboCop::Cop::Base
  MSG = "describe '%<name>s' comes after '%<after>s', but %<source>s defines %<name>s first. Move it above '%<after>s'."

  # @rbs return: void
  def on_new_investigation
    ast = processed_source.ast
    source = RuboCop::Cop::Bottrall::TestMapping.source_path(processed_source.file_path)
    return unless ast && source && File.exist?(source)

    ranks = RuboCop::Cop::Bottrall::TestMapping.method_names(source, config).each_with_index.to_h
    misplaced(method_describes(ast, ranks), ranks).each do |node, name, after|
      add_offense(node.send_node, message: message(name, after, source))
    end
  end

  # @rbs return: String
  def external_dependency_checksum
    RuboCop::Cop::Bottrall::TestMapping.method_names_checksum(config)
  end

  private

  # @rbs ast: RuboCop::AST::Node
  # @rbs ranks: Hash[String, Integer]
  # @rbs return: Array[[RuboCop::AST::BlockNode, String]]
  def method_describes(ast, ranks)
    RuboCop::Cop::Bottrall::TestMapping.describes(ast).select { |_node, name| ranks.key?(name) }
  end

  # @rbs describes: Array[[RuboCop::AST::BlockNode, String]]
  # @rbs ranks: Hash[String, Integer]
  # @rbs return: Array[[RuboCop::AST::BlockNode, String, String]]
  def misplaced(describes, ranks)
    describes.filter_map.with_index do |(node, name), position|
      after = describes.first(position).map(&:last).find { |earlier| ranks.fetch(earlier) > ranks.fetch(name) }
      [node, name, after] if after
    end
  end

  # @rbs name: String
  # @rbs after: String
  # @rbs source: String
  # @rbs return: String
  def message(name, after, source)
    format(MSG, name:, after:, source: RuboCop::PathUtil.smart_path(source))
  end
end
