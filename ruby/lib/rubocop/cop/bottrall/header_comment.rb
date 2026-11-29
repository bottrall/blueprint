# frozen_string_literal: true

class RuboCop::Cop::Bottrall::HeaderComment < RuboCop::Cop::Base
  MSG = 'Put the why at the line it explains, not above the method: ' \
        'rbs-inline copies a header comment into `sig/generated`. ' \
        "#{RuboCop::Cop::Bottrall::ProseComments::REFACTOR_HINT}".freeze #: String

  MAX_BODY_LINES = 3

  # @rbs node: RuboCop::AST::DefNode
  # @rbs return: void
  def on_def(node)
    return if body_lines(node.body) <= MAX_BODY_LINES

    RuboCop::Cop::Bottrall::ProseComments.of(header(node.first_line)).each { |comment| add_offense(comment) }
  end
  # @dynamic on_defs
  alias on_defs on_def

  private

  # @rbs body: RuboCop::AST::Node?
  # @rbs return: Integer
  def body_lines(body)
    body ? last_line(body) - body.first_line + 1 : 0
  end

  # @rbs body: RuboCop::AST::Node
  # @rbs return: Integer
  def last_line(body)
    body.each_node.filter_map do |node|
      location = node.loc
      # A heredoc's own node ends on its opener; its text runs on to the terminator.
      # A block with no parameters has an `args` node with no source range.
      location.is_a?(Parser::Source::Map::Heredoc) ? location.heredoc_end.line : node.source_range&.last_line
    end.max
  end

  # @rbs line: Integer
  # @rbs return: Array[Parser::Source::Comment]
  def header(line)
    (line - 1).downto(1)
      .lazy
      .map { |above| processed_source.comment_at_line(above) }
      .take_while { |comment| comment && comment_line?(comment.source_range.source_line) }
      .to_a
      .compact
      .reverse
  end
end
