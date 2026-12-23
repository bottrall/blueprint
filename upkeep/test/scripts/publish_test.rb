# frozen_string_literal: true

require 'test_helper'

describe 'publish.sh' do
  let(:app_only) { "^app\\.rb$\n" }

  def publish_agent_patch(safe_paths:, mode: 0o644, pr_list: { json: [{ number: 7 }] }, auto_merge: nil)
    Dir.mktmpdir do |root|
      repo = GitRepo.new(root)
      input = File.join(root, 'attempt')
      FileUtils.mkdir_p(input)
      File.write(File.join(input, 'patch.diff'), repo.patch({ 'app.rb' => "fixed\n" }, mode:))
      File.write(File.join(input, 'reply.md'), 'Fixed it.')
      File.write(File.join(input, 'meta.json'), JSON.generate(kind: 'agent', agent_exit: 0, usage: {}))
      result = ScriptRunner.run_bash(
        File.join(ScriptRunner::SCRIPTS, 'publish.sh'),
        dir: repo.dir,
        env: repo.env.merge(
          'IN' => input,
          'SAFE_PATHS' => safe_paths,
          'MAX_ATTEMPTS' => '2',
          'MODEL' => 'model',
          'REASONING' => 'high',
          'ATTEMPT_RESULT' => 'success',
          'RUN_URL' => 'https://example.invalid/run'
        ),
        gh_responses: { 'pr list' => pr_list, 'pr view 7' => { json: { autoMergeRequest: auto_merge } } }
      )
      [result.gh_calls, repo.pushed_files]
    end
  end

  def labelled_for_review?(...)
    gh_calls, = publish_agent_patch(...)
    gh_calls.any? { |call| call.end_with?('--add-label deps-review') }
  end

  it "doesn't open a PR when it can't read the open ones" do
    gh_calls, = publish_agent_patch(safe_paths: app_only, pr_list: { status: 1 })

    assert_empty gh_calls.grep(/\Apr create/)
  end

  it 'pushes nothing when a safe path is not a valid regex' do
    assert_empty publish_agent_patch(safe_paths: "[\n").last
  end

  it "pushes nothing when a patch needs review and auto-merge can't be turned off" do
    assert_empty publish_agent_patch(safe_paths: "\n", auto_merge: { mergeMethod: 'SQUASH' }).last
  end

  it 'pushes the patch' do
    assert_includes publish_agent_patch(safe_paths: app_only).last, 'app.rb'
  end

  it 'labels a patch outside the safe paths for review' do
    assert labelled_for_review?(safe_paths: "\n")
  end

  it 'labels a patch that makes a file executable for review' do
    assert labelled_for_review?(safe_paths: app_only, mode: 0o755)
  end

  it "doesn't label a patch inside the safe paths" do
    refute labelled_for_review?(safe_paths: app_only)
  end
end
