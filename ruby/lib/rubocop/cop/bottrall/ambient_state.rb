# frozen_string_literal: true

class RuboCop::Cop::Bottrall::AmbientState < RuboCop::Cop::Base
  MSG = 'Process-wide state is a collaborator: read it at the entry point and pass it in as a parameter ' \
        '(its default value may read it).'

  RESTRICT_ON_SEND = %i[now today].freeze #: Array[Symbol]
  # Set per frame or per thread, so there is nothing process-wide to inject.
  FRAME_LOCAL = %i[$~ $_ $! $@ $LAST_MATCH_INFO $LAST_READ_LINE $ERROR_INFO $ERROR_POSITION].freeze #: Array[Symbol]

  def_node_matcher :clock?, <<~PATTERN
    {
      (send (const {nil? cbase} :Time) :now ...)
      (send (const {nil? cbase} :Date) :today ...)
    }
  PATTERN

  def_node_matcher :process_constant?, '(const {nil? cbase} {:ENV :ObjectSpace})'

  # @rbs node: RuboCop::AST::SendNode
  # @rbs return: void
  def on_send(node)
    check(node) if clock?(node)
  end

  # @rbs node: RuboCop::AST::ConstNode
  # @rbs return: void
  def on_const(node)
    check(node) if process_constant?(node)
  end

  # @rbs node: RuboCop::AST::VarNode | RuboCop::AST::AsgnNode
  # @rbs return: void
  def on_gvar(node)
    check(node) unless FRAME_LOCAL.include?(node.name)
  end
  # @dynamic on_gvasgn
  alias on_gvasgn on_gvar

  private

  # @rbs node: RuboCop::AST::Node
  # @rbs return: void
  def check(node)
    return if file_name_matches_any?(processed_source.file_path, 'EntryPoints', false)
    return unless in_method_body?(node)

    add_offense(node)
  end

  # @rbs node: RuboCop::AST::Node
  # @rbs return: bool?
  def in_method_body?(node)
    # A default value sits in an `optarg` or `kwoptarg` inside the method's
    # arguments, so it's reached before the method itself.
    node.each_ancestor(:optarg, :kwoptarg, :any_def).first&.any_def_type?
  end
end
