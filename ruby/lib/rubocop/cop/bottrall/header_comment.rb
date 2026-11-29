# frozen_string_literal: true

class RuboCop::Cop::Bottrall::HeaderComment < RuboCop::Cop::Base
  MSG = 'Put the why at the line it explains, not above the method: ' \
        'rbs-inline copies a header comment into `sig/generated`. ' \
        "#{RuboCop::Cop::Bottrall::ProseComments::REFACTOR_HINT}".freeze

  MAX_BODY_LINES = 3

  def on_def(node)
    return if body_lines(node.body) <= MAX_BODY_LINES

    RuboCop::Cop::Bottrall::ProseComments.of(header(node.first_line)).each { |comment| add_offense(comment) }
  end
  alias on_defs on_def

  private

  def body_lines(body)
    body ? last_line(body) - body.first_line + 1 : 0
  end

  def last_line(body)
    body.each_node.filter_map do |node|
      # A heredoc's own node ends on its opener; its text runs on to the terminator.
      # A block with no parameters has an `args` node with no source range.
      node.loc.respond_to?(:heredoc_end) ? node.loc.heredoc_end.line : node.source_range&.last_line
    end.max
  end

  def header(line)
    (line - 1).downto(1)
      .lazy
      .map { |above| processed_source.comment_at_line(above) }
      .take_while { |comment| comment && comment_line?(comment.source_range.source_line) }
      .to_a
      .reverse
  end
end
