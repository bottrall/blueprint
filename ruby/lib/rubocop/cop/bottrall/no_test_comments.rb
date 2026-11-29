# frozen_string_literal: true

class RuboCop::Cop::Bottrall::NoTestComments < RuboCop::Cop::Base
  MSG = "Don't comment a test: say it in the test's name or an assertion message. " \
        "#{RuboCop::Cop::Bottrall::ProseComments::REFACTOR_HINT}".freeze #: String

  # @rbs return: void
  def on_new_investigation
    RuboCop::Cop::Bottrall::ProseComments.of(processed_source.comments).each { |comment| add_offense(comment) }
  end
end
