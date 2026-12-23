# frozen_string_literal: true

require 'test_helper'

describe 'merge.sh' do
  let(:passed) { { conclusion: 'SUCCESS' } }

  def merge(
    files: { 'app.rb' => "fixed\n" },
    delete: [],
    author: GitRepo::FIXER_EMAIL,
    mode: 0o644,
    safe_paths: "^app\\.rb$\n",
    prs: [{ number: 7 }],
    labels: [],
    checks: []
  )
    Dir.mktmpdir do |root|
      repo = GitRepo.new(root)
      repo.commit(files, email: author, mode:, delete:)
      env = repo.env
      result = ScriptRunner.run_bash(
        File.join(ScriptRunner::SCRIPTS, 'merge.sh'),
        dir: repo.dir,
        env: env.merge('SAFE_PATHS' => safe_paths),
        gh_responses: {
          'pr list' => { json: prs },
          'pr view 7' => { json: { labels: labels.map { |name| { name: } }, statusCheckRollup: checks } }
        }
      )
      [result.gh_calls.grep(/\Apr merge/), env.fetch('HEAD_SHA'), result.summary]
    end
  end

  def merged?(...) = merge(...).first.any?

  it "doesn't merge without an open PR" do
    refute merged?(prs: [])
  end

  %w[major needs-human deps-review].each do |label|
    it "doesn't merge a PR labelled #{label}" do
      refute merged?(labels: ['dependencies', label])
    end
  end

  it "leaves a branch the fixer hasn't committed to for Renovate" do
    assert_includes merge(author: 'someone@example.invalid').last, 'Renovate merges it'
  end

  it "doesn't merge when a safe path is not a valid regex" do
    refute merged?(safe_paths: "[\n")
  end

  it "doesn't merge fixer changes outside the safe paths" do
    refute merged?(safe_paths: "^Gemfile\\.lock$\n")
  end

  it "doesn't merge a file the fixer made executable" do
    refute merged?(mode: 0o755)
  end

  it "doesn't merge while a check is running" do
    refute merged?(checks: [passed, { conclusion: '' }])
  end

  it "doesn't merge when a check failed" do
    refute merged?(checks: [passed, { conclusion: 'FAILURE' }])
  end

  it 'merges when every check and commit status passed, was neutral or was skipped' do
    neutral, skipped = %w[NEUTRAL SKIPPED].map { |conclusion| { conclusion: } }

    assert merged?(labels: ['dependencies'], checks: [passed, neutral, skipped, { state: 'SUCCESS' }])
  end

  it 'merges when the fixer only deleted files' do
    assert merged?(files: {}, delete: ['README.md'], safe_paths: "^README\\.md$\n")
  end

  it 'merges only the commit CI passed on' do
    calls, head, = merge

    assert_equal ["pr merge 7 --repo bottrall/example --squash --delete-branch --match-head-commit #{head}"], calls
  end
end
