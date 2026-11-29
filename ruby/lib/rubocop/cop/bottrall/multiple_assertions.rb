# frozen_string_literal: true

# A test makes at most `Max` assertions (default 1), so a failure names exactly
# one broken behaviour. Minitest/MultipleAssertions only looks inside a class
# whose name ends in `Test`, so it never sees a spec written as a top-level
# `describe`; this cop checks every `it`, `test` and `specify` block wherever it
# is, plus `def test_*` methods. It counts `assert*`, `refute*` and `flunk`
# calls and `must_*` / `wont_*` expectations; in an `if` or `case` only the
# branch with the most assertions counts, as in Minitest/MultipleAssertions.
class RuboCop::Cop::Bottrall::MultipleAssertions < RuboCop::Cop::Base
  MSG = 'Test case has too many assertions [%<total>d/%<max>d].'

  TEST_BLOCKS = %i[it test specify].freeze #: Array[Symbol]
  ASSERTION = /\A(?:assert|refute)(?:_|\z)|\Aflunk\z/
  EXPECTATION = /\A(?:must|wont)_/

  # @rbs node: RuboCop::AST::BlockNode
  # @rbs return: void
  def on_block(node)
    return unless test_block?(node)

    check(node)
  end
  # @dynamic on_numblock
  alias on_numblock on_block
  # @dynamic on_itblock
  alias on_itblock on_block

  # @rbs node: RuboCop::AST::DefNode
  # @rbs return: void
  def on_def(node)
    return unless node.method_name.to_s.start_with?('test_') && !node.arguments?

    check(node)
  end

  private

  # @rbs node: RuboCop::AST::BlockNode | RuboCop::AST::DefNode
  # @rbs return: void
  def check(node)
    total = count(node.body)
    return if total <= max

    add_offense(node, message: format(MSG, total: total, max: max))
  end

  # @rbs return: Integer
  def max
    cop_config.fetch('Max', 1)
  end

  # @rbs node: RuboCop::AST::BlockNode
  # @rbs return: bool
  def test_block?(node)
    node.send_node.receiver.nil? && TEST_BLOCKS.include?(node.method_name)
  end

  # @rbs node: RuboCop::AST::Node?
  # @rbs return: Integer
  def count(node)
    return 0 unless node.is_a?(RuboCop::AST::Node)

    case node
    when RuboCop::AST::IfNode, RuboCop::AST::CaseNode, RuboCop::AST::CaseMatchNode
      most(node.branches)
    when RuboCop::AST::RescueNode
      count(node.body) + most(node.branches)
    when RuboCop::AST::BlockNode
      test_block?(node) ? 0 : count(node.send_node) + count(node.body)
    else
      own(node) + node.each_child_node.sum { |child| count(child) }
    end
  end

  # @rbs branches: Array[RuboCop::AST::Node?]
  # @rbs return: Integer
  def most(branches)
    branches.map { |branch| count(branch) }.max || 0
  end

  # @rbs node: RuboCop::AST::Node
  # @rbs return: Integer
  def own(node)
    return 0 unless node.instance_of?(RuboCop::AST::SendNode)

    name = node.method_name.to_s
    assertion = node.receiver.nil? && ASSERTION.match?(name)
    assertion || EXPECTATION.match?(name) ? 1 : 0
  end
end
