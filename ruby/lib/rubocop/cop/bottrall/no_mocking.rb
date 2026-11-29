# frozen_string_literal: true

# Flags `stub`, `Minitest::Mock`, and, for code under one of the
# `OwnedNamespaces`, methods patched in with `define_singleton_method` or
# `define_method` (directly, through `singleton_class`, or via `send`).
class RuboCop::Cop::Bottrall::NoMocking < RuboCop::Cop::Base
  MSG = "Don't mock code you own: inject a real lightweight fake instead. " \
        'Mock a genuine third party only at its API boundary.'

  def_node_matcher :singleton_patch, <<~PATTERN
    {
      (send $_ :define_singleton_method ...)
      (send (send $_ :singleton_class) :define_method ...)
      (send (send $_ :singleton_class) {:send :__send__} (sym :define_method) ...)
    }
  PATTERN

  def_node_matcher :class_patch, <<~PATTERN
    {
      (send $const :define_method ...)
      (send $const {:send :__send__} (sym :define_method) ...)
    }
  PATTERN

  # @rbs node: RuboCop::AST::ConstNode
  # @rbs return: void
  def on_const(node)
    add_offense(node) if node.const_name.delete_prefix('::') == 'Minitest::Mock'
  end

  # @rbs node: RuboCop::AST::SendNode
  # @rbs return: void
  def on_send(node)
    add_offense(node) if node.method?(:stub) || patches_owned_code?(node)
  end

  private

  # @rbs @owned_namespaces: Array[String]?

  # @rbs return: Array[String]
  def owned_namespaces
    @owned_namespaces ||= begin
      namespaces = cop_config['OwnedNamespaces'] #: Array[String]?
      Array(namespaces).map { |namespace| namespace.delete_prefix('::') }
    end
  end

  # @rbs node: RuboCop::AST::SendNode
  # @rbs return: bool
  def patches_owned_code?(node)
    return false if owned_namespaces.empty?

    receiver = singleton_patch(node) || class_patch(node)
    receiver ? owned?(receiver, node) : false
  end

  # @rbs receiver: RuboCop::AST::Node
  # @rbs node: RuboCop::AST::SendNode
  # @rbs return: bool
  def owned?(receiver, node)
    return owned_constant?(receiver) if receiver.is_a?(RuboCop::AST::ConstNode)

    receiver.lvar_type? && built_from_owned_constant?(receiver, node)
  end

  # @rbs node: RuboCop::AST::ConstNode
  # @rbs return: bool
  def owned_constant?(node)
    name = node.const_name.delete_prefix('::')
    owned_namespaces.any? { |namespace| name == namespace || name.start_with?("#{namespace}::") }
  end

  # @rbs receiver: RuboCop::AST::Node
  # @rbs node: RuboCop::AST::SendNode
  # @rbs return: bool
  def built_from_owned_constant?(receiver, node)
    parent = node.parent
    patch = parent.is_a?(RuboCop::AST::BlockNode) && parent.send_node.equal?(node) ? parent : node
    # Only a local built in the patch's own scope has a type the cop can see:
    # a block parameter or a helper's return value could be anything.
    scope = patch.each_ancestor(:any_block, :any_def).first || patch.ancestors.fetch(-1)
    scope.each_descendant(:lvasgn).any? do |assignment|
      value = assignment.expression
      constant = value.receiver if value&.send_type?
      assignment.name == receiver.children.first &&
        constant.is_a?(RuboCop::AST::ConstNode) && owned_constant?(constant)
    end
  end
end
