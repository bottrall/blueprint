# frozen_string_literal: true

class RuboCop::Cop::Bottrall::EnumeratorShapes < RuboCop::Cop::Base
  extend RuboCop::Cop::AutoCorrector

  MSG_INDEXED_MAP = 'Map with an index through `map.with_index`: `map.with_index(1)` rather than ' \
                    '`each.with_index(1).map`, `map.with_index` rather than `each_with_index.map`.'
  MSG_COMPACT = 'Build the array with a conditional rather than compacting a one-element literal: ' \
                '`c ? [] : [x]` rather than `[(x unless c)].compact`.'
  MSG_SPLATS = 'Join the arrays with `+`: `a + b` rather than `[*a, *b]`.'

  RESTRICT_ON_SEND = %i[map compact].freeze

  def_node_matcher :indexed_enumerator, <<~PATTERN
    (call ${(call _ :each_with_index) (call (call _ :each) :with_index _?)} :map ...)
  PATTERN

  def_node_matcher :compacted_single?, '(call (array !splat) :compact)'

  def_node_matcher :spliced_arrays?, '(array (splat !#literal_value?) (splat !#literal_value?)+)'

  # `+` joins only arrays, and a splatted literal is either not one or reads better written out in place.
  def_node_matcher :literal_value?, '{literal? (begin ... #literal_value?)}'

  def on_send(node)
    indexed_enumerator(node) { |enumerator| check_indexed_map(node, enumerator) }
    add_offense(node, message: MSG_COMPACT) if compacted_single?(node)
  end
  alias on_csend on_send

  def on_array(node)
    add_offense(node, message: MSG_SPLATS) if node.square_brackets? && spliced_arrays?(node)
  end

  private

  def check_indexed_map(map, enumerator)
    each = enumerator.method?(:with_index) ? enumerator.receiver : enumerator
    return if lazy?(each.receiver)

    range = each.loc.selector.join(map.source_range.end)
    add_offense(range, message: MSG_INDEXED_MAP) do |corrector|
      next if processed_source.contains_comment?(range)

      corrector.replace(range, "map.with_index#{arguments(enumerator.arguments + map.arguments)}")
    end
  end

  # `Enumerator::Lazy#map` needs a block, so `lazy.map.with_index` raises.
  def lazy?(receiver)
    receiver&.call_type? && (receiver.method?(:lazy) || lazy?(receiver.receiver))
  end

  def arguments(nodes)
    nodes.empty? ? '' : "(#{nodes.map(&:source).join(', ')})"
  end
end
