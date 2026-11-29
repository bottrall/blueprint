# frozen_string_literal: true

# rbs-inline and Steep type exactly one `Data.define` shape, so anything else
# (including `Struct`) is flagged.
class RuboCop::Cop::Bottrall::DataDefine < RuboCop::Cop::Base
  PLAIN_CLASS = 'use a plain class: frozen when nothing changes, with typed readers and a typed `initialize`'
  PLACEMENT_MSG = "Assign `Data.define` to a bare constant in its owner's body " \
                  "(`module Shop; Line = Data.define(...)`), or #{PLAIN_CLASS}.".freeze
  RECEIVER_MSG = 'Write `Data.define`, not `::Data.define`: rbs-inline only recognises the bare name.'
  MEMBER_MSG = "Give `Data.define` symbol members only, or #{PLAIN_CLASS}.".freeze
  ANNOTATION_MSG = 'Put each `Data.define` member on a line of its own between `Data.define(` and `)`, with a ' \
                   "trailing `#: Type`, or #{PLAIN_CLASS}.".freeze
  BLOCK_MSG = "Don't give `Data.define` a block: Steep can't see what it defines. Instead, #{PLAIN_CLASS}.".freeze
  BEHAVIOUR_MSG = "Don't add behaviour to a `Data.define` record: Steep can't see it. Instead, #{PLAIN_CLASS}.".freeze
  STRUCT_MSG = 'Never use `Struct`: rbs-inline makes its members optional but types them non-nil. For a record ' \
               "other code only reads, use a `Data.define` of typed fields; otherwise, #{PLAIN_CLASS}.".freeze

  BEHAVIOUR_METHODS = Set[
    :class_eval, :class_exec, :module_eval, :module_exec, :include, :extend, :prepend, :define_method
  ].freeze
  RESTRICT_ON_SEND = [:define, :new, *BEHAVIOUR_METHODS].freeze
  ANNOTATION = /\A#:\s*\S/

  def_node_matcher :data_define?, '(send (const {nil? cbase} :Data) :define ...)'
  def_node_matcher :struct_new?, '(send (const {nil? cbase} :Struct) :new ...)'
  def_node_matcher :behaviour_receiver, '(send $const %BEHAVIOUR_METHODS ...)'

  def on_new_investigation
    @records = processed_source.ast ? record_names(processed_source.ast) : []
  end

  def on_send(node)
    if data_define?(node)
      check_data_define(node)
    elsif struct_new?(node)
      add_offense(node, message: STRUCT_MSG)
    elsif (receiver = behaviour_receiver(node)) && @records.intersect?(lookups(receiver, module_nesting(receiver)))
      add_offense(node, message: BEHAVIOUR_MSG)
    end
  end

  def on_class(node)
    name = node.identifier
    nesting = module_nesting(node)
    # `class Name` opens Name in the innermost scope; only a qualified name is looked up.
    names = name.namespace ? lookups(name, nesting) : [qualify(nesting.first, name)]
    add_offense(name, message: BEHAVIOUR_MSG) if @records.intersect?(names)
  end

  private

  def record_names(ast)
    ast.each_node(:casgn).filter_map do |assignment|
      value = assignment.expression
      value = value.send_node if value&.any_block_type?
      qualify(module_nesting(assignment).first, assignment) if data_define?(value)
    end
  end

  def check_data_define(node)
    value = node.block_node || node
    assignment = value.parent if value.parent&.casgn_type?
    add_offense(node, message: PLACEMENT_MSG) unless owner_body_constant?(assignment)
    add_offense(node.receiver, message: RECEIVER_MSG) if node.receiver.absolute?
    add_offense(node.block_node, message: BLOCK_MSG) if node.block_literal?
    members, others = node.arguments.partition(&:sym_type?)
    others.each { |argument| add_offense(argument, message: MEMBER_MSG) }
    return unless lib_file?

    statement = assignment || value
    members.reject { |member| annotated?(member, node.arguments, statement) }.each do |member|
      add_offense(member, message: ANNOTATION_MSG)
    end
  end

  def owner_body_constant?(assignment)
    return false unless assignment && assignment.namespace.nil?

    body = assignment.parent&.begin_type? ? assignment.parent.parent : assignment.parent
    body&.type?(:class, :module)
  end

  # rbs-inline isn't run over tests, so only `lib/` needs the member types.
  def lib_file?
    config.path_relative_to_config(processed_source.file_path).match?(%r{(?:\A|/)lib/})
  end

  def annotated?(member, arguments, statement)
    line = member.first_line
    # rbs-inline reads a member's type only from a comment strictly between the
    # first and last lines of the constant assignment.
    statement.first_line < line && line < statement.last_line &&
      arguments.one? { |argument| argument.first_line == line } &&
      ANNOTATION.match?(processed_source.comment_at_line(line)&.text)
  end

  def module_nesting(node)
    nesting = node.each_ancestor(:class, :module).reverse_each.reduce([]) do |outer, scope|
      [qualify(outer.first, scope.identifier), *outer]
    end
    [*nesting, nil]
  end

  def lookups(const, scopes)
    scopes.map { |scope| qualify(scope, const) }
  end

  def qualify(scope, const)
    scope.nil? || const.absolute? ? const.const_name : "#{scope}::#{const.const_name}"
  end
end
