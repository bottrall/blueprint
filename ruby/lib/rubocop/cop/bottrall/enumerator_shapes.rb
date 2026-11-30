# frozen_string_literal: true

class RuboCop::Cop::Bottrall::EnumeratorShapes < RuboCop::Cop::Base
  extend RuboCop::Cop::AutoCorrector

  MSG_INDEXED_MAP = 'Map with an index through `map.with_index`: `map.with_index(1)` rather than ' \
                    '`each.with_index(1).map`, `map.with_index` rather than `each_with_index.map`.'
  MSG_COMPACT = 'Build the array with a conditional rather than compacting a one-element literal: ' \
                '`c ? [] : [x]` rather than `[(x unless c)].compact`.'
  MSG_SPLATS = 'Join the arrays with `+`: `a + b` rather than `[*a, *b]`.'

  RESTRICT_ON_SEND = %i[map compact].freeze #: Array[Symbol]

  def_node_matcher :indexed_enumerator, <<~PATTERN
    (call ${$(call _ :each_with_index) (call $(call _ :each) :with_index _?)} :map ...)
  PATTERN

  def_node_matcher :compacted_single?, '(call (array !splat) :compact)'

  def_node_matcher :spliced_arrays?, '(array (splat !#literal_value?) (splat !#literal_value?)+)'

  # `+` joins only arrays, and a splatted literal is either not one or reads better written out in place.
  def_node_matcher :literal_value?, '{literal? (begin ... #literal_value?)}'

  # @rbs node: RuboCop::AST::SendNode
  # @rbs return: void
  def on_send(node)
    indexed_enumerator(node) { |enumerator, each| check_indexed_map(node, enumerator, each) }
    add_offense(node, message: MSG_COMPACT) if compacted_single?(node)
  end
  # @dynamic on_csend
  alias on_csend on_send

  # @rbs node: RuboCop::AST::ArrayNode
  # @rbs return: void
  def on_array(node)
    add_offense(node, message: MSG_SPLATS) if node.square_brackets? && spliced_arrays?(node)
  end

  private

  # @rbs map: RuboCop::AST::SendNode
  # @rbs enumerator: RuboCop::AST::SendNode
  # @rbs each: RuboCop::AST::SendNode
  # @rbs return: void
  def check_indexed_map(map, enumerator, each)
    return if lazy?(each.receiver)

    range = each.loc.selector.join(map.source_range.end)
    add_offense(range, message: MSG_INDEXED_MAP) do |corrector|
      next if processed_source.contains_comment?(range)

      corrector.replace(range, "map.with_index#{arguments(enumerator.arguments + map.arguments)}")
    end
  end

  # @rbs receiver: RuboCop::AST::Node?
  # @rbs return: bool
  def lazy?(receiver)
    # `Enumerator::Lazy#map` needs a block, so `lazy.map.with_index` raises.
    receiver.is_a?(RuboCop::AST::SendNode) && (receiver.method?(:lazy) || lazy?(receiver.receiver))
  end

  # @rbs nodes: Array[RuboCop::AST::Node]
  # @rbs return: String
  def arguments(nodes)
    nodes.empty? ? '' : "(#{nodes.map(&:source).join(', ')})"
  end
end
