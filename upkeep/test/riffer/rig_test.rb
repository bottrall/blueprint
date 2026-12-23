# frozen_string_literal: true

require 'test_helper'
require 'open3'
require 'tempfile'

describe 'rig.rb' do
  def run_ruby(code, env)
    fake, rig = %w[test/support/fake_riffer.rb riffer/rig.rb].map { |path| File.expand_path("../../#{path}", __dir__) }
    Open3.capture2e(env, 'ruby', '-r', fake, '-e', code, rig)
  end

  def client(token: 'one', env: {}, code: 'puts JSON.generate(Riffer.config.anthropic.client.call)')
    Tempfile.create('token') do |file|
      file.write("#{token}\n")
      file.close
      run_ruby("load ARGV.first; #{code}", { 'ANTHROPIC_TOKEN_FILE' => file.path, **env }).first
    end
  end

  it "leaves riffer's own client in place without a token file" do
    assert_equal "nil\n", run_ruby('load ARGV.first; p Riffer.config.anthropic.client', {}).first
  end

  it 'fails a request when the token file is empty' do
    assert_includes client(token: ''), 'holds no Anthropic access token'
  end

  it "sends the token file's token" do
    assert_equal %({"api_key":"one"}\n), client
  end

  it 'sends the new token once the file changes' do
    code = "Riffer.config.anthropic.client.call; File.write(ENV.fetch('ANTHROPIC_TOKEN_FILE'), 'two'); " \
           'puts JSON.generate(Riffer.config.anthropic.client.call)'

    assert_equal %({"api_key":"two"}\n), client(code:)
  end

  it 'uses the configured base URL' do
    assert_equal %({"api_key":"one","base_url":"https://example.invalid"}\n),
                 client(env: { 'ANTHROPIC_BASE_URL' => 'https://example.invalid' })
  end
end
