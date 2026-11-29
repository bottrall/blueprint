# frozen_string_literal: true

# Flags a class with a superclass, unless the superclass is
#
# - listed in `AllowedParents` (framework-mandated parents),
# - named `...Error`, or
# - a core class that is `Exception` or descends from `StandardError`.
class RuboCop::Cop::Bottrall::NoInheritance < RuboCop::Cop::Base
  MSG = "Compose, don't inherit: pass collaborators in, share code through a mixin, and describe " \
        'contracts as RBS interfaces. Only errors and the framework parents in AllowedParents may be ' \
        'superclasses; for a one-off framework parent, add a scoped disable with a reason.'

  # @rbs node: RuboCop::AST::ClassNode
  # @rbs return: void
  def on_class(node)
    parent = node.parent_class
    return unless parent
    return if parent.is_a?(RuboCop::AST::ConstNode) && allowed?(parent.const_name.delete_prefix('::'))

    add_offense(parent)
  end

  private

  # @rbs name: String
  # @rbs return: bool
  def allowed?(name)
    allowed_parents.include?(name) || name.end_with?('Error') || core_error?(name)
  end

  # @rbs return: Array[String]
  def allowed_parents
    parents = cop_config['AllowedParents'] #: Array[String]?
    Array(parents).map { |parent| parent.delete_prefix('::') }
  end

  # @rbs name: String
  # @rbs return: bool
  def core_error?(name)
    # Only core classes, defined in C, resolve the same in every process: a
    # gem's or the project's own error classes aren't loaded when the cop runs.
    return false unless Object.const_defined?(name) && Object.const_source_location(name) == []

    parent = Object.const_get(name)
    parent.is_a?(Class) && (parent.equal?(Exception) || parent <= StandardError)
  end
end
