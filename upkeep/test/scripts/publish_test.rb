# frozen_string_literal: true

require 'test_helper'

describe 'publish.sh' do
  let(:nothing_safe) { { 'SAFE_PATHS' => "\n" } }
  let(:agent) { { kind: 'agent', agent_exit: 0, usage: { input_tokens: 5 } } }
  let(:mechanical) { { kind: 'mechanical' } }

  def publish(meta, env: {}, prs: { json: [{ number: 7 }] }, auto_merge: nil, fixer_commits: 0)
    Dir.mktmpdir do |root|
      repo = GitRepo.new(root)
      repo.commit({ 'Gemfile.lock' => "updated\n" })
      fixer_commits.times { |i| repo.commit({ 'app.rb' => "try #{i}\n" }, email: GitRepo::FIXER_EMAIL) }
      patch = block_given? ? yield(repo) : repo.patch({ 'app.rb' => "fixed\n" })
      input = File.join(root, 'attempt')
      Dir.mkdir(input)
      { 'patch.diff' => patch, 'reply.md' => 'Fixed it.', 'meta.json' => JSON.generate(meta) }
        .each { |name, content| File.write(File.join(input, name), content) }
      result = ScriptRunner.run_bash(
        File.join(ScriptRunner::SCRIPTS, 'publish.sh'),
        dir: repo.dir,
        env: repo.env.merge(
          'IN' => input,
          'SAFE_PATHS' => "^app\\.rb$\n",
          'MAX_ATTEMPTS' => '2',
          'MODEL' => 'model',
          'REASONING' => 'high',
          'ATTEMPT_RESULT' => 'success',
          'RUN_URL' => 'https://example.invalid/run',
          **env
        ),
        gh_responses: { 'pr list' => prs, 'pr view 7' => { json: { autoMergeRequest: auto_merge } } }
      )
      [result, repo.pushed_files, repo.pushed_author]
    end
  end

  def labels(...) = publish(...).first.gh_calls.filter_map { |call| call[/--add-label (\S+)/, 1] }

  def comments(...) = publish(...).first.gh_calls.grep(/\Apr comment/).join

  def pushed(...) = publish(...)[1]

  def pushed_author(...) = publish(...).last

  describe 'when the attempt crashed' do
    let(:crashed) { { 'ATTEMPT_RESULT' => 'failure' } }

    it 'labels the PR needs-human' do
      assert_equal ['needs-human'], labels(agent, env: crashed)
    end

    it 'links the run' do
      assert_includes comments(agent, env: crashed), 'https://example.invalid/run'
    end

    it 'pushes nothing' do
      assert_empty pushed(agent, env: crashed)
    end
  end

  describe "when the attempt's result kind is unknown" do
    it 'fails' do
      refute_predicate publish({ kind: 'other' }).first, :success
    end
  end

  describe 'when the attempt gave up' do
    let(:gave_up) { { kind: 'gave-up' } }

    it 'labels the PR needs-human' do
      assert_equal ['needs-human'], labels(gave_up)
    end

    it "turns off the PR's auto-merge" do
      calls = publish(gave_up).first.gh_calls

      assert_includes calls, 'pr merge 7 --repo bottrall/example --disable-auto'
    end

    it 'says how many attempts were made' do
      assert_includes comments(gave_up, fixer_commits: 2), 'after 2 fixer attempts'
    end
  end

  describe 'when there were no credentials' do
    let(:no_credentials) { { kind: 'no-credentials', reason: 'No key.' } }

    it 'labels the PR needs-human' do
      assert_equal ['needs-human'], labels(no_credentials)
    end

    it 'gives the reason' do
      assert_includes comments(no_credentials), 'No key.'
    end
  end

  describe 'with a scripted fix' do
    it 'pushes nothing when the patch changes another file' do
      assert_empty pushed(mechanical)
    end

    it 'pushes nothing when the patch makes the lockfile executable' do
      assert_empty(pushed(mechanical) { |repo| repo.patch({ 'rbs_collection.lock.yaml' => "new\n" }, mode: 0o755) })
    end

    describe 'when the patch only updates the lockfile' do
      let(:update) { ->(repo) { repo.patch({ 'rbs_collection.lock.yaml' => "new\n" }) } }

      it 'pushes it' do
        assert_includes pushed(mechanical, &update), 'rbs_collection.lock.yaml'
      end

      it 'commits as the author Renovate ignores' do
        assert_equal 'deps-mechanical@bottrall-deps.invalid', pushed_author(mechanical, &update)
      end
    end
  end

  describe "with the agent's fix" do
    it "doesn't open a PR when it can't read the open ones" do
      assert_empty publish(agent, prs: { status: 1 }).first.gh_calls.grep(/\Apr create/)
    end

    it "opens a PR titled after the branch's first commit when there is none" do
      calls = publish(agent, prs: { json: [] }).first.gh_calls

      assert_includes calls.grep(/\Apr create/).join, '--title change '
    end

    describe 'when the branch has had every attempt' do
      it 'labels the PR needs-human' do
        assert_equal ['needs-human'], labels(agent, fixer_commits: 2)
      end

      it 'pushes nothing' do
        assert_empty pushed(agent, fixer_commits: 2)
      end
    end

    ['0', 0.5, nil].each do |agent_exit|
      it "fails when the agent's exit status is #{agent_exit.inspect} rather than an integer" do
        refute_predicate publish(agent.merge(agent_exit:)).first, :success
      end
    end

    it 'hands an empty patch to a human' do
      assert_equal(['needs-human'], labels(agent) { '' })
    end

    describe 'when the run errored' do
      let(:errored) { agent.merge(agent_exit: 1) }

      it 'labels the PR needs-human' do
        assert_equal ['needs-human'], labels(errored)
      end

      it 'pushes nothing' do
        assert_empty pushed(errored)
      end
    end

    it 'pushes nothing when the patch is malformed' do
      assert_empty(pushed(agent) { "not a patch\n" })
    end

    it "pushes nothing when the patch doesn't apply to the branch" do
      stale = lambda do |repo|
        repo.commit({ 'app.rb' => "one\n" })
        patch = repo.patch({ 'app.rb' => "two\n" })
        repo.commit({ 'app.rb' => "three\n" })
        patch
      end

      assert_empty pushed(agent, &stale)
    end

    it 'pushes nothing when the patch adds a symlink' do
      assert_empty(pushed(agent) { |repo| repo.symlink_patch('app.rb', '/etc/passwd') })
    end

    it 'pushes nothing when the patch adds a submodule and has git ignore it' do
      assert_empty(pushed(agent) { |repo| repo.submodule_patch('vendored') })
    end

    it 'pushes nothing when a file name needs quoting' do
      assert_empty(pushed(agent) { |repo| repo.patch({ "app\n.rb" => "fixed\n" }) })
    end

    describe 'when the patch touches .github/' do
      let(:workflow) { { '.github/ci.yml' => "name: ci\n" } }

      it 'pushes nothing' do
        assert_empty(pushed(agent) { |repo| repo.patch(workflow) })
      end

      it 'pushes nothing when it renames a file out of there' do
        rename = lambda do |repo|
          repo.commit(workflow)
          repo.rename_patch('.github/ci.yml', 'app.rb')
        end

        assert_empty pushed(agent, &rename)
      end

      it "pushes nothing when it moves a file out of there without saying it's a rename" do
        move = lambda do |repo|
          repo.commit(workflow)
          <<~PATCH
            diff --git a/.github/ci.yml b/app.rb
            --- a/.github/ci.yml
            +++ b/app.rb
            @@ -1 +1 @@
            -name: ci
            +fixed
          PATCH
        end

        assert_empty pushed(agent, &move)
      end
    end

    %w[upkeep/scripts/lib.sh default.json].each do |path|
      it "pushes nothing when the patch touches workshop's #{path}" do
        workshop = { 'REPO' => 'bottrall/workshop' }

        assert_empty(pushed(agent, env: workshop) { |repo| repo.patch({ path => "changed\n" }) })
      end
    end

    it 'pushes nothing when a safe path is not a valid regex' do
      assert_empty pushed(agent, env: { 'SAFE_PATHS' => "[\n" })
    end

    it "pushes nothing when a patch needs review and auto-merge can't be turned off" do
      assert_empty pushed(agent, env: nothing_safe, auto_merge: { mergeMethod: 'SQUASH' })
    end

    it 'pushes the patch' do
      assert_includes pushed(agent), 'app.rb'
    end

    it 'commits as the fixer' do
      assert_equal GitRepo::FIXER_EMAIL, pushed_author(agent)
    end

    it "pushes another repo's patch to default.json" do
      assert_includes pushed(agent) { |repo| repo.patch({ 'default.json' => "changed\n" }) }, 'default.json'
    end

    it 'pushes a patch that deletes a file' do
      env = { 'SAFE_PATHS' => "^README\\.md$\n" }

      assert_includes pushed(agent, env:) { |repo| repo.deletion_patch('README.md') }, 'README.md'
    end

    it 'pushes a patch from a run that hit its step limit' do
      assert_includes pushed(agent.merge(agent_exit: 3)), 'app.rb'
    end

    it 'labels a patch outside the safe paths for review' do
      assert_equal ['deps-review'], labels(agent, env: nothing_safe)
    end

    it 'labels a rename from outside the safe paths for review' do
      assert_equal(['deps-review'], labels(agent) { |repo| repo.rename_patch('README.md', 'app.rb') })
    end

    it 'labels a patch that makes a file executable for review' do
      assert_equal(['deps-review'], labels(agent) { |repo| repo.patch({ 'app.rb' => "fixed\n" }, mode: 0o755) })
    end

    it "doesn't label a patch inside the safe paths" do
      assert_empty labels(agent)
    end

    it "comments with the agent's reply, the files and the usage" do
      assert_match(/Fixed it\..*- `app\.rb`.*riffer exit 0 · usage <code>{"input_tokens":5}/m, comments(agent))
    end
  end
end
