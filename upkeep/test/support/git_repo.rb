# frozen_string_literal: true

require 'fileutils'
require 'open3'

class GitRepo
  BRANCH = 'renovate/all-minor-patch'
  FIXER_EMAIL = 'deps-fixer@bottrall-deps.invalid'

  attr_reader :dir

  def initialize(root)
    @dir = File.join(root, 'checkout')
    @remote = File.join(root, 'remote.git')
    git('init', '--quiet', '--bare', @remote, chdir: root)
    git('init', '--quiet', '--initial-branch=main', @dir, chdir: root)
    commit({ 'README.md' => "base\n" }, email: 'someone@example.invalid')
    git('update-ref', 'refs/remotes/origin/main', 'HEAD')
    git('checkout', '--quiet', '-b', BRANCH)
  end

  def commit(files, email:)
    write(files)
    git('add', '--all')
    git('-c', 'user.name=test', '-c', "user.email=#{email}", 'commit', '--quiet', '--message', 'change')
  end

  def patch(files, mode:)
    write(files)
    File.chmod(mode, *files.keys.map { |path| File.join(@dir, path) })
    git('add', '--all')
    git('diff', '--cached', '--binary').tap { git('reset', '--quiet', '--hard') }
  end

  def pushed_files
    git('log', '--all', '--format=', '--name-only', chdir: @remote).lines(chomp: true)
  end

  def env
    {
      'REPO' => 'bottrall/example',
      'BRANCH' => BRANCH,
      'BASE' => 'main',
      'HEAD_SHA' => git('rev-parse', 'HEAD').strip,
      'GH_TOKEN' => 'token',
      'GIT_CONFIG_COUNT' => '1',
      'GIT_CONFIG_KEY_0' => "url.#{@remote}.insteadOf",
      'GIT_CONFIG_VALUE_0' => 'https://x-access-token:token@github.com/bottrall/example.git'
    }
  end

  private

  def write(files)
    files.each do |path, content|
      target = File.join(@dir, path)
      FileUtils.mkdir_p(File.dirname(target))
      File.write(target, content)
    end
  end

  def git(*args, chdir: @dir)
    stdout, stderr, status = Open3.capture3('git', *args, chdir:)
    raise "git #{args.join(' ')}: #{stderr}" unless status.success?

    stdout
  end
end
