# frozen_string_literal: true

require 'test_helper'

describe 'fix.yml' do
  describe 'the token that merges' do
    let(:permissions) do
      token_step = Workflow.load('fix').dig('jobs', 'merge', 'steps').find { |step| step['id'] == 'app' }
      token_step.fetch('with')
    end

    it 'can write workflows, because GitHub refuses to let an App merge a change to one without it' do
      assert_equal 'write', permissions['permission-workflows']
    end

    it "can read Actions, because gh's check rollup reads each check run's workflow name" do
      assert_equal 'read', permissions['permission-actions']
    end
  end
end
