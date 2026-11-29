# frozen_string_literal: true

# Every `rubocop:disable` / `rubocop:todo`, and every coverage exclusion, has
# to say why: end it with `-- <reason>`.
class RuboCop::Cop::Bottrall::RequireDisableReason < RuboCop::Cop::Base
  MSG = 'Add a reason to the disable directive: end it with `-- <reason>`.'
  COVERAGE_MSG = 'Add a reason to the coverage exclusion: end it with `-- <reason>`.'

  DISABLE_DIRECTIVE = /\A#\s*rubocop\s*:\s*(?:disable|todo)\b/
  COVERAGE_DIRECTIVE = /\A#\s*simplecov\s*:\s*disable\b/
  # SimpleCov reads `:nocov:` only on a line of its own.
  NOCOV = /\A#\s*:nocov:/
  REASON = /\s--\s*\S/

  def on_new_investigation
    unexplained(matching(DISABLE_DIRECTIVE)).each { |comment| add_offense(comment) }
    unexplained(matching(COVERAGE_DIRECTIVE) + nocov_openers).each do |comment|
      add_offense(comment, message: COVERAGE_MSG)
    end
  end

  private

  def matching(directive)
    processed_source.comments.select { |comment| directive.match?(comment.text) }
  end

  # Alternate markers open and close the excluded block, so only an opening one needs a reason.
  def nocov_openers
    matching(NOCOV).select { |comment| begins_its_line?(comment.source_range) }.each_slice(2).map(&:first)
  end

  def unexplained(comments)
    comments.reject { |comment| REASON.match?(comment.text) }
  end
end
