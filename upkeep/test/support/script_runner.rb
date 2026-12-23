# frozen_string_literal: true

require 'json'
require 'open3'
require 'tmpdir'

module ScriptRunner
  extend self

  UPKEEP = File.expand_path('../..', __dir__)
  SCRIPTS = File.join(UPKEEP, 'scripts')

  Result = Data.define(:stdout, :success, :gh_calls, :outputs)

  def run_bash(*, env:, gh_responses: {}, dir: Dir.pwd, stdin: '')
    Dir.mktmpdir do |tmp|
      log, responses, outputs = %w[log responses outputs].map { |name| File.join(tmp, name) }
      [log, outputs].each { |path| File.write(path, '') }
      File.write(responses, JSON.generate(gh_responses))
      sandbox = {
        'PATH' => "#{File.join(__dir__, 'fake_gh')}:#{ENV.fetch('PATH')}",
        'FAKE_GH_LOG' => log,
        'FAKE_GH_RESPONSES' => responses,
        'GITHUB_STEP_SUMMARY' => File::NULL,
        'GITHUB_OUTPUT' => outputs
      }
      stdout, _stderr, status = Open3.capture3(sandbox.merge(env), 'bash', *, chdir: dir, stdin_data: stdin)
      calls = File.readlines(log).map { |line| JSON.parse(line).join(' ') }
      Result.new(stdout:, success: status.success?, gh_calls: calls, outputs: File.read(outputs))
    end
  end
end
