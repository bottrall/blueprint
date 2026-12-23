# frozen_string_literal: true

module Upkeep::AttemptOutcome
  extend self

  EXIT_CODE_WHEN_OUT_OF_STEPS = 3

  # @rbs kind: untyped
  # @rbs agent_exit: untyped
  # @rbs patch_empty: bool
  # @rbs previous_attempts: Integer
  # @rbs max_attempts: Integer
  # @rbs return: String
  def decide(kind:, agent_exit:, patch_empty:, previous_attempts:, max_attempts:)
    case kind
    when 'mechanical', 'gave-up', 'no-credentials' then kind
    when 'agent'
      previous_attempts < max_attempts ? decide_agent(agent_exit, patch_empty) : 'gave-up'
    else "refuse unknown result kind: #{kind.inspect}"
    end
  end

  private

  # @rbs agent_exit: untyped
  # @rbs patch_empty: bool
  # @rbs return: String
  def decide_agent(agent_exit, patch_empty)
    return "refuse agent_exit isn't an integer" unless agent_exit.is_a?(Integer)

    !patch_empty && [0, EXIT_CODE_WHEN_OUT_OF_STEPS].include?(agent_exit) ? 'agent' : 'unusable'
  end
end
