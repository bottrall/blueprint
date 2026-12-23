# frozen_string_literal: true

require 'test_helper'

describe 'fix.yml' do
  describe 'CURRENT_CHECK' do
    def current_check(refs: {}, status: 0)
      ScriptRunner.run_bash(
        '-c',
        Workflow.load('fix').dig('env', 'CURRENT_CHECK'),
        env: { 'REPO' => 'bottrall/example', 'BRANCH' => 'renovate/lint', 'HEAD_SHA' => 'head' },
        gh_responses: {
          'api repos/bottrall/example/git/matching-refs/heads/renovate/lint' => {
            json: refs.map { |ref, sha| { ref:, object: { sha: } } },
            status:
          }
        }
      )
    end

    it "fails when the branch can't be read" do
      refute_predicate current_check(status: 1), :success
    end

    it 'is false when the branch is gone, even if a longer branch name matches' do
      assert_equal "ok=false\n", current_check(refs: { 'refs/heads/renovate/lint-2' => 'head' }).outputs
    end

    it 'is false when the branch has moved on' do
      assert_equal "ok=false\n", current_check(refs: { 'refs/heads/renovate/lint' => 'newer' }).outputs
    end

    it 'is true when the branch is still at the commit CI ran on' do
      assert_equal "ok=true\n", current_check(refs: { 'refs/heads/renovate/lint' => 'head' }).outputs
    end
  end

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
