# frozen_string_literal: true

class RuboCop::Cop::Bottrall::NoMethodShadowing < RuboCop::Cop::Base
  MSG = '`%<name>s` shadows the method of the same name in the enclosing class or module: ' \
        'call the method instead, or name the variable for how its value differs.'

  BODIES = %i[class module sclass].freeze #: Array[Symbol]

  def_node_matcher :class_constructor_block?, <<~PATTERN
    (block (send (const {nil? cbase} {:Class :Module :Struct :Data}) {:new :define} ...) ...)
  PATTERN

  # @rbs @method_names: Hash[RuboCop::AST::Node, Set[Symbol]]

  # @rbs return: Class
  def self.joining_forces = RuboCop::Cop::VariableForce

  # @rbs return: void
  def on_new_investigation
    cache = {} #: Hash[RuboCop::AST::Node, Set[Symbol]]
    @method_names = cache.compare_by_identity
  end

  # @rbs (RuboCop::Cop::Bottrall::_Variable variable, top _variable_table) -> void
  def after_declaring_variable(variable, _variable_table)
    declaration = variable.declaration_node
    body = enclosing_body(declaration)
    return unless body && method_names(body).include?(variable.name)

    map = declaration.loc
    # A regexp's named captures are declared by the whole `=~`, which has no name of its own.
    location = map.is_a?(Parser::Source::Map::Variable) ? map.name : declaration
    add_offense(location, message: format(MSG, name: variable.name))
  end

  private

  # @rbs body: RuboCop::AST::Node
  # @rbs return: Set[Symbol]
  def method_names(body)
    @method_names[body] ||= defined_methods(body)
  end

  # @rbs body: RuboCop::AST::Node
  # @rbs return: Set[Symbol]
  def defined_methods(body)
    body.each_descendant(:def, :defs)
        .select { |definition| enclosing_body(definition).equal?(body) }
        .to_set(&:method_name)
  end

  # @rbs node: RuboCop::AST::Node
  # @rbs return: RuboCop::AST::Node?
  def enclosing_body(node)
    node.each_ancestor.find { |ancestor| BODIES.include?(ancestor.type) || class_constructor_block?(ancestor) }
  end
end
