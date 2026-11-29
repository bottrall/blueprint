# frozen_string_literal: true

# A comment says what is true now: history, deferred work and tool versions go
# stale while the code around them stays the same.
class RuboCop::Cop::Bottrall::NoHistoryComments < RuboCop::Cop::Base
  MSG = 'Say what the code does now: drop the history, TODO or tool version, ' \
        'and file an issue for work left to do. ' \
        "#{RuboCop::Cop::Bottrall::ProseComments::REFACTOR_HINT}".freeze #: String

  HISTORY = /
    \b(?:
      previously | no\ longer | for\ now | yet | todo | fixme |
      # "X is used to build Y" is the passive voice, not history.
      (?<!\bis\ |\bare\ |\bbe\ |\bbeen\ |\bbeing\ |\bwas\ |\bwere\ )used\ to
    )\b
  /ix
  TOOL_VERSION = /\b[A-Z][\w-]*\s+v?\d+\.\d+|\b[a-z][\w-]*\s+v?\d+\.\d+\.\d+/
  CODE_SPAN = /`[^`]*`/

  # @rbs return: void
  def on_new_investigation
    RuboCop::Cop::Bottrall::ProseComments.of(processed_source.comments)
                                         .select { |comment| stale?(comment.text.gsub(CODE_SPAN, '')) }
                                         .each { |comment| add_offense(comment) }
  end

  private

  # @rbs prose: String
  # @rbs return: bool
  def stale?(prose)
    HISTORY.match?(prose) || TOOL_VERSION.match?(prose)
  end
end
