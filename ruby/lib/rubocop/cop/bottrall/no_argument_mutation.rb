# frozen_string_literal: true

class RuboCop::Cop::Bottrall::NoArgumentMutation < RuboCop::Cop::Base
  MSG = "Don't mutate an argument: return a new value instead, for example `[*x].freeze`."

  MUTATORS = %i[
    << []= append clear concat delete fill freeze insert pop prepend push replace shift unshift update
  ].to_set.freeze #: Set[Symbol]
  BANG = /\w!\z/
  # A *rest or **options parameter is a new array or hash on every call, so it isn't the caller's object.
  CALLER_OWNED = %i[arg optarg kwarg kwoptarg].freeze #: Array[Symbol]

  # @rbs return: Class
  def self.joining_forces = RuboCop::Cop::VariableForce

  # @rbs (RuboCop::Cop::Bottrall::_Scope scope, top _variable_table) -> void
  def after_leaving_scope(scope, _variable_table)
    scope.variables.each_value { |variable| check(variable) if caller_owned?(variable) }
  end

  private

  # @rbs variable: RuboCop::Cop::Bottrall::_Variable
  # @rbs return: bool
  def caller_owned?(variable)
    variable.method_argument? && CALLER_OWNED.include?(variable.declaration_node.type)
  end

  # @rbs variable: RuboCop::Cop::Bottrall::_Variable
  # @rbs return: void
  def check(variable)
    # A reference a reassignment may reach (items = items.dup) may hold a copy, not the caller's object.
    reached_by_reassignment = variable.assignments.flat_map(&:references)
    variable.references
            .map(&:node)
            .select { |node| node.lvar_type? && reached_by_reassignment.none? { |reference| reference.equal?(node) } }
            .filter_map { |node| mutation(node) }
            .each { |call| add_offense(call) }
  end

  # @rbs argument: RuboCop::AST::Node
  # @rbs return: RuboCop::AST::Node?
  def mutation(argument)
    call = argument.parent
    return unless call.is_a?(RuboCop::AST::SendNode) && call.receiver.equal?(argument)
    return call if mutator?(call.method_name)

    target = call.parent
    target if call.method?(:[]) && target.is_a?(RuboCop::AST::OpAsgnNode) && target.lhs.equal?(call)
  end

  # @rbs name: Symbol
  # @rbs return: bool
  def mutator?(name)
    MUTATORS.include?(name) || BANG.match?(name)
  end
end
