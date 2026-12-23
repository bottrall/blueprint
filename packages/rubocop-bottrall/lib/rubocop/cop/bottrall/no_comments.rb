# frozen_string_literal: true

class RuboCop::Cop::Bottrall::NoComments < RuboCop::Cop::Base
  MSG = "Delete the comment and make the code obvious: rename what's unclear, or redesign what needs " \
        'explaining. Pin a why in a test only as a last resort. The one exception is a workaround for an ' \
        "actual issue in third-party code we don't control: say why it's needed and link the issue's URL. " \
        'Never add a URL just to keep a comment.'

  ANNOTATION = /\A#(?:[\[|]|:(?!nocov:)|\s*@(?:rbs|dynamic|type|implements)\b)/
  ANNOTATION_CONTINUATION = /\A#(?:\s{2,}\S|\s*\z)/
  SHEBANG = /\A#!/
  LICENSE_NOTICE = /\A#\s*(?:SPDX-License-Identifier:|Copyright\b)/
  RELEASE_PLEASE_MARKER = /\A#\s*x-release-please-(?:(?:start-)?(?:version|major|minor|patch)|end)\s*\z/
  MACHINE_INSTRUCTION = Regexp.union(SHEBANG, LICENSE_NOTICE, RELEASE_PLEASE_MARKER) #: Regexp

  SUPPRESSION = /#\s*(?:steep:ignore|simplecov:(?:disable|enable)|:nocov:)/
  URL = %r{\bhttps?://[^\s/]}

  # @rbs return: void
  def on_new_investigation
    processed_source.comments
                    .chunk_while { |above, below| continues_annotation?(above, below) }
                    .reject { |run| ANNOTATION.match?(run.first.text) }
                    .flatten
                    .reject { |comment| machine_instruction?(comment.text) }
                    .chunk_while { |above, below| continues_comment?(above, below) }
                    .reject { |lines| links_issue?(lines) }
                    .flatten
                    .each { |comment| add_offense(comment) }
  end

  private

  # @rbs above: Parser::Source::Comment
  # @rbs below: Parser::Source::Comment
  # @rbs return: bool
  def continues_annotation?(above, below)
    below.loc.line == above.loc.line + 1 && ANNOTATION_CONTINUATION.match?(below.text)
  end

  # @rbs above: Parser::Source::Comment
  # @rbs below: Parser::Source::Comment
  # @rbs return: bool
  def continues_comment?(above, below)
    below.loc.line == above.loc.line + 1 && [above, below].all? { |comment| wrappable?(comment) }
  end

  # @rbs comment: Parser::Source::Comment
  # @rbs return: bool
  def wrappable?(comment)
    RuboCop::Cop::Bottrall::LeadingComments::WHOLE_LINE.match?(comment.source_range.source_line) &&
      !suppression?(comment)
  end

  # @rbs comment: Parser::Source::Comment
  # @rbs return: bool
  def suppression?(comment)
    !RuboCop::DirectiveComment.new(comment).mode.nil? || SUPPRESSION.match?(comment.text)
  end

  # @rbs lines: Array[Parser::Source::Comment]
  # @rbs return: bool
  def links_issue?(lines)
    lines.any? { |comment| URL.match?(comment.text) } &&
      lines.none? { |comment| suppression?(comment) }
  end

  # @rbs text: String
  # @rbs return: bool
  def machine_instruction?(text)
    MACHINE_INSTRUCTION.match?(text) || RuboCop::MagicComment.parse(text).valid?
  end
end
