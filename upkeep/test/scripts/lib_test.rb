# frozen_string_literal: true

require 'test_helper'

describe 'lib.sh' do
  describe 'unsafe_files' do
    let(:gemfile_lock_only) { "^Gemfile\\.lock$\n" }

    def unsafe_files(files, safe_paths)
      ScriptRunner.run_bash(
        '-euo',
        'pipefail',
        '-c',
        'source "$0/lib.sh"; unsafe_files',
        ScriptRunner::SCRIPTS,
        env: { 'SAFE_PATHS' => safe_paths },
        stdin: files
      )
    end

    it 'fails when a safe path is not a valid regex' do
      refute_predicate unsafe_files("app.rb\n", "#{gemfile_lock_only}[\n"), :success
    end

    it 'prints the files no safe path matches' do
      assert_equal "app.rb\n", unsafe_files("Gemfile.lock\napp.rb\n", gemfile_lock_only).stdout
    end

    it 'prints every file when there are no safe paths' do
      assert_equal "Gemfile.lock\n", unsafe_files("Gemfile.lock\n", "\n").stdout
    end

    it 'succeeds when every file is safe' do
      assert_predicate unsafe_files("Gemfile.lock\n", gemfile_lock_only), :success
    end
  end
end
