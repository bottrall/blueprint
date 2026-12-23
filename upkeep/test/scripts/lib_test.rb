# frozen_string_literal: true

require 'test_helper'

describe 'lib.sh' do
  def run_function(name, **)
    ScriptRunner.run_bash('-euo', 'pipefail', '-c', "source \"$0/lib.sh\"; #{name}", ScriptRunner::SCRIPTS, **)
  end

  describe 'fixer_files' do
    def fixer_files
      Dir.mktmpdir do |root|
        repo = GitRepo.new(root)
        yield repo
        run_function('fixer_files', dir: repo.dir, env: repo.env).stdout.lines(chomp: true).sort
      end
    end

    it 'prints both paths of a file the fixer moved' do
      files = fixer_files do |repo|
        repo.commit({ 'app.rb' => "base\n" }, email: GitRepo::FIXER_EMAIL, delete: ['README.md'])
      end

      assert_equal %w[README.md app.rb], files
    end

    it 'prints a submodule the fixer had git ignore' do
      files = fixer_files do |repo|
        repo.add_ignored_submodule('vendored')
        repo.commit({}, email: GitRepo::FIXER_EMAIL)
      end

      assert_equal %w[.gitmodules vendored], files
    end

    it "leaves out other authors' files" do
      assert_empty(fixer_files { |repo| repo.commit({ 'app.rb' => "theirs\n" }) })
    end
  end

  describe 'unsafe_files' do
    let(:gemfile_lock_only) { "^Gemfile\\.lock$\n" }

    def unsafe_files(files, safe_paths)
      run_function('unsafe_files', env: { 'SAFE_PATHS' => safe_paths }, stdin: files)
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
