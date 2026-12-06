# frozen_string_literal: true

class RuboCop::Cop::Bottrall::RequireDisableReason < RuboCop::Cop::Base
  MSG = 'Add a reason to the disable directive: end it with `-- <reason>`.'
  COVERAGE_MSG = 'Add a reason to the coverage exclusion: end it with `-- <reason>`.'

  DISABLE_DIRECTIVE = /\A#\s*rubocop\s*:\s*(?:disable|todo)\b/
  COVERAGE_DIRECTIVE = /\A#\s*simplecov\s*:\s*disable\b/
  NOCOV = /\A#\s*:nocov:/
  REASON = /\s--\s*\S/

  # @rbs return: void
  def on_new_investigation
    unexplained(matching(DISABLE_DIRECTIVE)).each { |comment| add_offense(comment) }
    unexplained(matching(COVERAGE_DIRECTIVE) + nocov_openers).each do |comment|
      add_offense(comment, message: COVERAGE_MSG)
    end
  end

  private

  # @rbs directive: Regexp
  # @rbs return: Array[Parser::Source::Comment]
  def matching(directive)
    processed_source.comments.select { |comment| directive.match?(comment.text) }
  end

  # @rbs return: Array[Parser::Source::Comment]
  def nocov_openers
    matching(NOCOV).select { |comment| begins_its_line?(comment.source_range) }.each_slice(2).map(&:first)
  end

  # @rbs comments: Array[Parser::Source::Comment]
  # @rbs return: Array[Parser::Source::Comment]
  def unexplained(comments)
    comments.reject { |comment| REASON.match?(comment.text) }
  end
end
