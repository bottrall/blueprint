# frozen_string_literal: true

require 'json'
require 'open3'
require 'tmpdir'

module ScriptRunner
  extend self

  UPKEEP = File.expand_path('../..', __dir__)
  SCRIPTS = File.join(UPKEEP, 'scripts')

  Result = Data.define(:stdout, :success, :gh_calls, :outputs, :summary, :fakes)

  def run_bash(*, env:, gh_responses: {}, dir: Dir.pwd, stdin: '')
    Dir.mktmpdir do |tmp|
      log, responses, outputs, summary = %w[log responses outputs summary].map { |name| File.join(tmp, name) }
      state = File.join(tmp, 'state')
      Dir.mkdir(state)
      [log, outputs, summary].each { |path| File.write(path, '') }
      File.write(responses, JSON.generate(gh_responses))
      sandbox = {
        'PATH' => "#{File.join(__dir__, 'fake_bin')}:#{ENV.fetch('PATH')}",
        'FAKE_GH_LOG' => log,
        'FAKE_GH_RESPONSES' => responses,
        'FAKE_STATE' => state,
        'GITHUB_STEP_SUMMARY' => summary,
        'GITHUB_OUTPUT' => outputs
      }
      stdout, _stderr, status = Open3.capture3(sandbox.merge(env), 'bash', *, chdir: dir, stdin_data: stdin)
      Result.new(
        stdout:,
        success: status.success?,
        gh_calls: File.readlines(log).map { |line| JSON.parse(line).join(' ') },
        outputs: File.read(outputs),
        summary: File.read(summary),
        fakes: Dir.children(state).to_h { |name| [name.to_sym, File.read(File.join(state, name))] }
      )
    end
  end
end
