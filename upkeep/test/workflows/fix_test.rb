# frozen_string_literal: true

require 'test_helper'
require 'yaml'

describe 'fix.yml' do
  describe 'CURRENT_CHECK' do
    def current_check(refs: {}, status: 0)
      workflow = YAML.load_file(File.join(ScriptRunner::UPKEEP, '../.github/workflows/fix.yml'))
      ScriptRunner.run_bash(
        '-c',
        workflow.dig('env', 'CURRENT_CHECK'),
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
end
