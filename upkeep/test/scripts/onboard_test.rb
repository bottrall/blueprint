# frozen_string_literal: true

require 'test_helper'

describe 'onboard.sh' do
  def onboard(repo: 'example', variables: [], tree: [], failing: nil, app: JSON.generate(client_id: 'client'))
    responses = {
      'api repos/bottrall/example/git/ref/heads/main' => { json: { object: { sha: 'base' } } },
      'api repos/bottrall/example/git/trees/base' => { json: { tree: } },
      'api repos/bottrall/example/contents/.github/workflows/ci.yml' => {
        json: { content: ['name: ci'].pack('m') }
      },
      'variable list' => { json: variables }
    }
    failure = failing ? { failing => { json: { message: 'Server Error' }, status: 1 } } : {}
    Dir.mktmpdir do |home|
      config = File.join(home, '.config/bottrall-deps')
      FileUtils.mkdir_p(config)
      File.write(File.join(config, 'app.json'), app)
      File.write(File.join(config, 'app.pem'), 'key')
      ScriptRunner.run_bash(
        File.join(ScriptRunner::SCRIPTS, 'onboard.sh'),
        repo,
        env: { 'HOME' => home },
        gh_responses: responses.merge(failure)
      )
    end
  end

  def repository_lists(**)
    onboard(**).gh_calls.grep(/\Avariable set/).map { |call| call.split('--body ').last }
  end

  def upload(path, **)
    onboard(**).gh_calls.find { |call| call.start_with?("api -X PUT repos/bottrall/example/contents/#{path} ") }
  end

  def uploaded(path) = upload(path)[/-f content=(.+?)( -f sha=| --silent)/m, 1].unpack1('m')

  it 'does nothing without a repo name' do
    assert_empty onboard(repo: '').gh_calls
  end

  it "sets no secrets when it can't read the App's client ID" do
    assert_empty onboard(app: '{').gh_calls.grep(/\Asecret set/)
  end

  it "uploads nothing when it can't read the repo's files" do
    assert_nil upload('renovate.json', failing: 'api repos/bottrall/example/git/trees/base')
  end

  it "leaves the repository list alone when it can't be read" do
    assert_empty repository_lists(failing: 'variable list')
  end

  it 'leaves the repository list alone when it already has the repo' do
    assert_empty repository_lists(variables: [{ name: 'RENOVATE_REPOSITORIES', value: 'bottrall/example' }])
  end

  it 'extends the shared preset' do
    assert_equal ['github>bottrall/workshop'], JSON.parse(uploaded('renovate.json')).fetch('extends')
  end

  it "runs the fixer when the repo's CI workflow finishes" do
    assert_equal ['ci'], YAML.load(uploaded('.github/workflows/deps.yml')).dig(true, 'workflow_run', 'workflows')
  end

  it 'opens a PR' do
    assert_equal 1, onboard.gh_calls.grep(%r{\Apr create --repo bottrall/example }).size
  end

  it 'uploads a new file without a SHA' do
    refute_includes upload('renovate.json', tree: [{ path: 'other.json', sha: 'blob' }]), '-f sha='
  end

  it "replaces an existing file by giving that file's SHA" do
    assert_includes upload('renovate.json', tree: [{ path: 'renovate.json', sha: 'blob' }]), '-f sha=blob'
  end

  it "starts the repository list when the variable doesn't exist" do
    assert_equal ['bottrall/example'], repository_lists(variables: [{ name: 'OTHER', value: 'x' }])
  end

  it 'adds the repo to the existing repository list' do
    assert_equal ['bottrall/one,bottrall/example'],
                 repository_lists(variables: [{ name: 'RENOVATE_REPOSITORIES', value: 'bottrall/one' }])
  end
end
