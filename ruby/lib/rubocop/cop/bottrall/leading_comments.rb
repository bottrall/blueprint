# frozen_string_literal: true

module RuboCop::Cop::Bottrall::LeadingComments
  extend self

  WHOLE_LINE = /\A\s*#/

  # @rbs processed_source: RuboCop::AST::ProcessedSource
  # @rbs line: Integer
  # @rbs return: Array[Parser::Source::Comment]
  def of(processed_source, line)
    (line - 1).downto(1)
      .lazy
      .map { |above| processed_source.comment_at_line(above) }
      .take_while { |comment| comment && WHOLE_LINE.match?(comment.source_range.source_line) }
      .to_a
      .compact
  end
end
