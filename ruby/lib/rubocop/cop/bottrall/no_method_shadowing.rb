# frozen_string_literal: true

class RuboCop::Cop::Bottrall::NoMethodShadowing < RuboCop::Cop::Base
  MSG = '`%<name>s` shadows the method of the same name in the enclosing class or module: ' \
        'call the method instead, or name the variable for how its value differs.'

  BODIES = %i[class module sclass].freeze

  def_node_matcher :class_constructor_block?, <<~PATTERN
    (block (send (const {nil? cbase} {:Class :Module :Struct :Data}) {:new :define} ...) ...)
  PATTERN

  def self.joining_forces = RuboCop::Cop::VariableForce

  def after_declaring_variable(variable, _variable_table)
    declaration = variable.declaration_node
    body = enclosing_body(declaration)
    return unless body && method_names(body).include?(variable.name)

    # A regexp's named captures are declared by the whole `=~`, which has no name of its own.
    location = declaration.match_with_lvasgn_type? ? declaration : declaration.loc.name
    add_offense(location, message: format(MSG, name: variable.name))
  end

  private

  def method_names(body)
    (@method_names ||= {}.compare_by_identity)[body] ||= defined_methods(body)
  end

  def defined_methods(body)
    body.each_descendant(:def, :defs)
        .select { |definition| enclosing_body(definition).equal?(body) }
        .to_set(&:method_name)
  end

  def enclosing_body(node)
    node.each_ancestor.find { |ancestor| BODIES.include?(ancestor.type) || class_constructor_block?(ancestor) }
  end
end
