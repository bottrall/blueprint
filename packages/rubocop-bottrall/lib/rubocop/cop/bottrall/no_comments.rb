# frozen_string_literal: true

class RuboCop::Cop::Bottrall::NoComments < RuboCop::Cop::Base
  MSG = "Delete the comment and make the code obvious: rename what's unclear, or redesign what needs " \
        'explaining. Pin a why in a test only as a last resort.'

  ANNOTATION = /\A#(?:[\[|]|:(?!nocov:)|\s*@(?:rbs|dynamic|type|implements)\b)/
  ANNOTATION_CONTINUATION = /\A#(?:\s{2,}\S|\s*\z)/
  SHEBANG = /\A#!/
  LICENSE_NOTICE = /\A#\s*(?:SPDX-License-Identifier:|Copyright\b)/
  RELEASE_PLEASE_MARKER = /\A#\s*x-release-please-(?:(?:start-)?(?:version|major|minor|patch)|end)\s*\z/
  MACHINE_INSTRUCTION = Regexp.union(SHEBANG, LICENSE_NOTICE, RELEASE_PLEASE_MARKER) #: Regexp

  # @rbs return: void
  def on_new_investigation
    processed_source.comments
                    .chunk_while { |above, below| continues_annotation?(above, below) }
                    .reject { |run| ANNOTATION.match?(run.first.text) }
                    .flatten
                    .reject { |comment| machine_instruction?(comment.text) }
                    .each { |comment| add_offense(comment) }
  end

  private

  # @rbs above: Parser::Source::Comment
  # @rbs below: Parser::Source::Comment
  # @rbs return: bool
  def continues_annotation?(above, below)
    below.loc.line == above.loc.line + 1 && ANNOTATION_CONTINUATION.match?(below.text)
  end

  # @rbs text: String
  # @rbs return: bool
  def machine_instruction?(text)
    MACHINE_INSTRUCTION.match?(text) || RuboCop::MagicComment.parse(text).valid?
  end
end
