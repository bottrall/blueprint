# frozen_string_literal: true

require 'test_helper'

describe 'attempt.sh' do
  let(:api_key) { { 'ANTHROPIC_API_KEY' => 'static-key' } }
  let(:federation) do
    {
      'ANTHROPIC_FEDERATION_RULE_ID' => 'rule',
      'ANTHROPIC_ORGANIZATION_ID' => 'organization',
      'ANTHROPIC_SERVICE_ACCOUNT_ID' => 'account',
      'ANTHROPIC_WORKSPACE_ID' => '',
      'ACTIONS_ID_TOKEN_REQUEST_URL' => 'https://example.invalid/token?v=1',
      'ACTIONS_ID_TOKEN_REQUEST_TOKEN' => 'request-token'
    }
  end
  let(:lockfiles) { { 'rbs_collection.yaml' => "gems\n", 'rbs_collection.lock.yaml' => "old\n" } }
  let(:edit_app) { { 'FAKE_RIFFER' => 'echo fixed >app.rb' } }

  def attempt(env, files: {}, scripts: {}, fixer_commits: 0, log: 'CI failed here')
    Dir.mktmpdir do |root|
      repo = GitRepo.new(root)
      repo.commit({ 'app.rb' => "broken\n", '.gitignore' => "/node_modules/\n", **files })
      repo.commit(scripts, mode: 0o755)
      fixer_commits.times { |i| repo.commit({ 'try' => i.to_s }, email: GitRepo::FIXER_EMAIL) }
      out = File.join(root, 'out')
      result = ScriptRunner.run_bash(
        File.join(ScriptRunner::SCRIPTS, 'attempt.sh'),
        dir: repo.dir,
        env: repo.env.merge(
          'HOME' => root,
          'OUT' => out,
          'TOOLING' => ScriptRunner::UPKEEP,
          'ACTIONS_TOKEN' => 'actions-token',
          'RUN_ID' => '9',
          'MODEL' => 'model',
          'REASONING' => 'high',
          'MAX_STEPS' => '5',
          'MAX_ATTEMPTS' => '2',
          **env
        ),
        gh_responses: { 'run view 9' => { text: log } }
      )
      meta, patch, reply = %w[meta.json patch.diff reply.md].map { |name| File.read(File.join(out, name)) }
      { result:, meta: JSON.parse(meta, symbolize_names: true), files: repo.patched_files(patch), reply: }
    end
  end

  def agent_env(env) = attempt(env)[:result].fakes.fetch(:riffer_env)

  describe 'with a stale rbs collection lockfile' do
    let(:relock) { { 'FAKE_BUNDLE' => 'echo new >rbs_collection.lock.yaml' } }

    it 'hands over the updated lockfile' do
      assert_equal({ 'rbs_collection.lock.yaml' => "new\n" }, attempt(relock, files: lockfiles)[:files])
    end

    it "doesn't run the agent" do
      assert_equal 'mechanical', attempt(relock, files: lockfiles)[:meta][:kind]
    end
  end

  it 'runs the agent when the rbs collection lockfile is current' do
    assert_equal 'agent', attempt(api_key, files: lockfiles)[:meta][:kind]
  end

  it "runs the agent when the repo doesn't configure an rbs collection" do
    env = api_key.merge('FAKE_BUNDLE' => 'echo new >rbs_collection.lock.yaml')
    files = lockfiles.slice('rbs_collection.lock.yaml')

    assert_equal 'agent', attempt(env, files:)[:meta][:kind]
  end

  it 'gives up once the branch has had every attempt' do
    assert_equal 'gave-up', attempt(api_key, fixer_commits: 2)[:meta][:kind]
  end

  describe 'without usable credentials' do
    it 'reports a caller that grants no identity token' do
      env = federation.merge('ACTIONS_ID_TOKEN_REQUEST_URL' => '')

      assert_match(/doesn't grant `id-token: write`/, attempt(env)[:meta][:reason])
    end

    {
      'GitHub returns no identity token' => { 'FAKE_IDENTITY_TOKEN' => '' },
      'Anthropic refuses the exchange' => { 'FAKE_EXCHANGE_STATUS' => '22' },
      'Anthropic returns no access token' => { 'FAKE_ACCESS_TOKEN' => '' }
    }.each do |failure, env|
      it "reports a failed exchange when #{failure}" do
        assert_match(/\ACouldn't exchange/, attempt(federation.merge(env))[:meta][:reason])
      end
    end

    it 'reports that none are configured' do
      assert_match(/\ANo Anthropic credentials/, attempt({ 'ANTHROPIC_API_KEY' => '' })[:meta][:reason])
    end
  end

  describe 'with workload identity federation' do
    def exchanges(env) = attempt(env)[:result].fakes.fetch(:exchanges).lines.map { |line| JSON.parse(line) }

    it 'leaves unset IDs out of the exchange' do
      assert_equal %w[assertion federation_rule_id grant_type organization_id service_account_id],
                   exchanges(federation).first.keys.sort
    end

    it "summarizes the identity token's claims" do
      assert_includes attempt(federation)[:result].summary, '"sub": "repo:bottrall/example"'
    end

    it 'keeps the identity token out of the summary' do
      refute_includes attempt(federation)[:result].summary, '.signature'
    end

    describe 'while the agent is running' do
      let(:until_refreshed) do
        federation.merge(
          'FAKE_RIFFER' => 'for _ in {1..200}; do grep -qx anthropic-1 "$ANTHROPIC_TOKEN_FILE" || break; ' \
                           'command -p sleep 0.05; done; cat "$ANTHROPIC_TOKEN_FILE" >token'
        )
      end

      it 'replaces the token' do
        refute_equal 'anthropic-1', attempt(until_refreshed)[:files].fetch('token')
      end

      it "waits for half the token's life before replacing it" do
        assert_equal '300', attempt(until_refreshed)[:result].fakes.fetch(:sleeps).lines(chomp: true).first
      end

      it 'mints an identity token for every exchange, because each one can be exchanged only once' do
        assertions = exchanges(until_refreshed).map { |exchange| exchange.fetch('assertion') }

        assert_equal assertions.uniq, assertions
      end
    end

    it "gives riffer a placeholder key, because riffer-rig won't start without one" do
      assert_match(/^ANTHROPIC_API_KEY=unused/, agent_env(federation))
    end
  end

  describe 'running the agent' do
    it "keeps the job's GitHub credentials from it" do
      refute_match(/^ACTIONS_(ID_)?TOKEN/, agent_env(federation))
    end

    it 'gives it the failed CI log' do
      assert_includes attempt(api_key)[:result].fakes.fetch(:riffer_context), 'CI failed here'
    end

    it 'gives it only the end of a long CI log' do
      log = "a line\n" * 100_000

      assert_operator attempt(api_key, log:)[:result].fakes.fetch(:riffer_context).bytesize, :<, 70_000
    end

    it 'cuts a long dependency diff short' do
      files = { 'Gemfile.lock' => "a gem\n" * 100_000 }

      assert_operator attempt(api_key, files:)[:result].fakes.fetch(:riffer_context).bytesize, :<, 50_000
    end

    it 'replies with its last message' do
      events = %w[first last].map { |content| JSON.generate(type: 'text_done', content:) }.join("\n")

      assert_equal "last\n", attempt(api_key.merge('FAKE_RIFFER' => "echo '#{events}'"))[:reply]
    end

    it 'replies with the error when it sent no message' do
      event = JSON.generate(type: 'error', message: 'overloaded')

      assert_equal "riffer failed: overloaded\n", attempt(api_key.merge('FAKE_RIFFER' => "echo '#{event}'"))[:reply]
    end

    it 'says so when it sent nothing' do
      assert_equal "(no reply)\n", attempt(api_key)[:reply]
    end

    it 'reports its exit status and usage' do
      event = JSON.generate(type: 'turn_end', usage: { input_tokens: 5 })
      meta = attempt(api_key.merge('FAKE_RIFFER' => "echo '#{event}'; exit 3"))[:meta]

      assert_equal({ kind: 'agent', reason: '', agent_exit: 3, usage: { input_tokens: 5 } }, meta)
    end
  end

  describe 'the patch' do
    it 'is empty when only setup changed anything' do
      scripts = { 'bin/setup' => "#!/bin/sh\necho setup >setup.log\n" }

      assert_empty attempt(api_key, scripts:)[:files]
    end

    it "has the agent's changes" do
      assert_equal({ 'app.rb' => "fixed\n" }, attempt(api_key.merge(edit_app))[:files])
    end

    it 'has what bin/generate wrote' do
      scripts = { 'bin/generate' => "#!/bin/sh\necho generated >out.rbs\n" }

      assert_equal({ 'out.rbs' => "generated\n" }, attempt(api_key, scripts:)[:files])
    end

    it 'leaves out what setup changed' do
      scripts = { 'bin/setup' => "#!/bin/sh\necho setup | tee README.md >setup.log\n" }

      assert_equal ['app.rb'], attempt(api_key.merge(edit_app), scripts:)[:files].keys
    end

    it 'leaves out what a failed rbs collection update changed' do
      env = api_key.merge('FAKE_BUNDLE' => 'echo partial >rbs_collection.lock.yaml; false')

      assert_empty attempt(env, files: lockfiles)[:files]
    end

    it "applies to the branch when setup had already rewritten the agent's file" do
      scripts = { 'bin/setup' => "#!/bin/sh\necho setup >app.rb\n" }

      assert_equal({ 'app.rb' => "fixed\n" }, attempt(api_key.merge(edit_app), scripts:)[:files])
    end

    it 'leaves out installed dependencies, whether or not the repo ignores them' do
      installs = { 'FAKE_RIFFER' => 'mkdir vendor node_modules; touch vendor/a node_modules/b' }

      assert_empty attempt(api_key.merge(installs))[:files]
    end
  end
end
