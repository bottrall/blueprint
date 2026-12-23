# frozen_string_literal: true

require 'test_helper'

describe 'merge.sh' do
  def merged?(safe_paths:)
    Dir.mktmpdir do |root|
      repo = GitRepo.new(root)
      repo.commit({ 'app.rb' => "fixed\n" }, email: GitRepo::FIXER_EMAIL)
      result = ScriptRunner.run_bash(
        File.join(ScriptRunner::SCRIPTS, 'merge.sh'),
        dir: repo.dir,
        env: repo.env.merge('SAFE_PATHS' => safe_paths),
        gh_responses: {
          'pr list' => { json: [{ number: 7 }] },
          'pr view 7' => { json: { labels: [], statusCheckRollup: [] } }
        }
      )
      result.gh_calls.any? { |call| call.start_with?('pr merge 7 ') }
    end
  end

  it "doesn't merge when a safe path is not a valid regex" do
    refute merged?(safe_paths: "[\n")
  end

  it "doesn't merge fixer changes outside the safe paths" do
    refute merged?(safe_paths: "^Gemfile\\.lock$\n")
  end

  it 'merges fixer changes inside the safe paths' do
    assert merged?(safe_paths: "^app\\.rb$\n")
  end
end
