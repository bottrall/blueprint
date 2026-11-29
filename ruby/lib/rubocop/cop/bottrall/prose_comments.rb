# frozen_string_literal: true

# Picks out the prose comments the comment cops judge: a comment a tool reads
# isn't prose.
module RuboCop::Cop::Bottrall::ProseComments
  extend self

  REFACTOR_HINT = "If the comment explains something the code can't show, refactor the code so it's obvious."

  ANNOTATION = /\A#(?:\s*@\S|[:\[|])/
  SHEBANG_OR_DIRECTIVE = /\A#(?:!|\s*(?:rubocop\s*:|steep:|:\w+:))/
  BLANK = /\A#\s*\z/
  INDENTED = /\A#\s{2,}\S/

  # @rbs comments: Array[Parser::Source::Comment]
  # @rbs return: Array[Parser::Source::Comment]
  def of(comments)
    comments.chunk_while { |above, below| continues?(above, below) }
            .reject { |run| ANNOTATION.match?(run.first.text) }
            .flatten
            .select { |comment| prose?(comment.text) }
  end

  private

  # @rbs above: Parser::Source::Comment
  # @rbs below: Parser::Source::Comment
  # @rbs return: bool
  def continues?(above, below)
    below.loc.line == above.loc.line + 1 && [INDENTED, BLANK].any? { |pattern| pattern.match?(below.text) }
  end

  # @rbs text: String
  # @rbs return: bool
  def prose?(text)
    [ANNOTATION, SHEBANG_OR_DIRECTIVE, BLANK].none? { |pattern| pattern.match?(text) } &&
      !RuboCop::MagicComment.parse(text).valid?
  end
end
