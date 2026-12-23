# frozen_string_literal: true

require 'test_helper'

describe Upkeep::AttemptOutcome do
  describe '.decide' do
    def decide(kind: 'agent', agent_exit: 0, patch_empty: false, previous_attempts: 0)
      meta = { 'kind' => kind, 'agent_exit' => agent_exit }
      Upkeep::AttemptOutcome.decide(meta:, patch_empty:, previous_attempts:, max_attempts: 2)
    end

    %w[mechanical gave-up no-credentials].each do |kind|
      it "passes on #{kind}" do
        assert_equal kind, decide(kind:)
      end
    end

    it 'gives up once the branch has had every attempt' do
      assert_equal 'gave-up', decide(previous_attempts: 2)
    end

    ['0', 0.5, nil].each do |agent_exit|
      it "refuses #{agent_exit.inspect} as the agent's exit status" do
        assert_equal "refuse agent_exit isn't an integer", decide(agent_exit:)
      end
    end

    it 'finds an empty patch unusable' do
      assert_equal 'unusable', decide(patch_empty: true)
    end

    it 'finds a patch from a run that errored unusable' do
      assert_equal 'unusable', decide(agent_exit: 1)
    end

    it "uses the agent's patch on the last attempt" do
      assert_equal 'agent', decide(previous_attempts: 1)
    end

    it 'uses the patch from a run that hit its step limit' do
      assert_equal 'agent', decide(agent_exit: 3)
    end

    it 'refuses an unknown kind on one line' do
      assert_equal 'refuse unknown result kind: "a\nb"', decide(kind: "a\nb")
    end
  end
end
