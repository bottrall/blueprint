# frozen_string_literal: true

require 'test_helper'

describe 'onboard.sh' do
  def onboard(variables: [], tree: [], failing: nil, app: JSON.generate(client_id: 'client'))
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
        'example',
        env: { 'HOME' => home },
        gh_responses: responses.merge(failure)
      )
    end
  end

  def repository_lists(**)
    onboard(**).gh_calls.grep(/\Avariable set/).map { |call| call.split('--body ').last }
  end

  def renovate_config_upload(**)
    onboard(**).gh_calls.find { |call| call.start_with?('api -X PUT repos/bottrall/example/contents/renovate.json') }
  end

  it "sets no secrets when it can't read the App's client ID" do
    assert_empty onboard(app: '{').gh_calls.grep(/\Asecret set/)
  end

  it "uploads nothing when it can't read the repo's files" do
    assert_nil renovate_config_upload(failing: 'api repos/bottrall/example/git/trees/base')
  end

  it "leaves the repository list alone when it can't be read" do
    assert_empty repository_lists(failing: 'variable list')
  end

  it 'leaves the repository list alone when it already has the repo' do
    assert_empty repository_lists(variables: [{ name: 'RENOVATE_REPOSITORIES', value: 'bottrall/example' }])
  end

  it 'uploads a new file without a SHA' do
    refute_includes renovate_config_upload(tree: [{ path: 'other.json', sha: 'blob' }]), '-f sha='
  end

  it "replaces an existing file by giving that file's SHA" do
    assert_includes renovate_config_upload(tree: [{ path: 'renovate.json', sha: 'blob' }]), '-f sha=blob'
  end

  it "starts the repository list when the variable doesn't exist" do
    assert_equal ['bottrall/example'], repository_lists(variables: [{ name: 'OTHER', value: 'x' }])
  end

  it 'adds the repo to the existing repository list' do
    assert_equal ['bottrall/one,bottrall/example'],
                 repository_lists(variables: [{ name: 'RENOVATE_REPOSITORIES', value: 'bottrall/one' }])
  end
end
