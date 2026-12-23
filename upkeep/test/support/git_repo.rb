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
    commit({ 'README.md' => "base\n" })
    git('checkout', '--quiet', '-b', BRANCH)
  end

  def commit(files, email: 'someone@example.invalid', mode: 0o644, delete: [])
    write(files, mode)
    delete.each { |path| File.delete(File.join(@dir, path)) }
    git('add', '--all')
    identity = ['-c', 'user.name=test', '-c', "user.email=#{email}"]
    git(*identity, 'commit', '--quiet', '--allow-empty', '--message', 'change')
    git('update-ref', "refs/remotes/origin/#{git('branch', '--show-current').strip}", 'HEAD')
  end

  def patch(files, mode: 0o644)
    write(files, mode)
    diff
  end

  def deletion_patch(path)
    File.delete(File.join(@dir, path))
    diff
  end

  def symlink_patch(path, target)
    File.symlink(target, File.join(@dir, path))
    diff
  end

  def rename_patch(from, to)
    git('mv', from, to)
    diff('--find-renames')
  end

  def submodule_patch(path)
    add_ignored_submodule(path)
    diff('--ignore-submodules=none')
  end

  def add_ignored_submodule(path)
    write({ '.gitmodules' => "[submodule \"#{path}\"]\n\tpath = #{path}\n\turl = ./#{path}\n\tignore = all\n" }, 0o644)
    FileUtils.mkdir_p(File.join(@dir, path))
    git('update-index', '--add', '--cacheinfo', "160000,#{git('rev-parse', 'HEAD').strip},#{path}")
  end

  def patched_files(patch)
    git('reset', '--quiet', '--hard', "origin/#{BRANCH}")
    return {} if patch.empty?

    git('apply', '--index', stdin: patch)
    git('diff', '--cached', '--name-only', '--diff-filter=d').lines(chomp: true).to_h do |path|
      [path, File.read(File.join(@dir, path))]
    end
  end

  def pushed_files
    git('log', '--all', '--format=', '--name-only', chdir: @remote).lines(chomp: true)
  end

  def pushed_author
    git('log', '--all', '--max-count=1', '--format=%ae', chdir: @remote).strip
  end

  def env
    {
      'REPO' => 'bottrall/example',
      'BRANCH' => BRANCH,
      'BASE' => 'main',
      'HEAD_SHA' => git('rev-parse', 'HEAD').strip,
      'GH_TOKEN' => 'token',
      'GIT_CONFIG_COUNT' => '2',
      'GIT_CONFIG_KEY_0' => "url.#{@remote}.insteadOf",
      'GIT_CONFIG_VALUE_0' => 'https://x-access-token:token@github.com/bottrall/example.git',
      'GIT_CONFIG_KEY_1' => "url.#{@remote}.insteadOf",
      'GIT_CONFIG_VALUE_1' => 'https://x-access-token:token@github.com/bottrall/workshop.git'
    }
  end

  private

  def write(files, mode)
    files.each do |path, content|
      target = File.join(@dir, path)
      FileUtils.mkdir_p(File.dirname(target))
      File.write(target, content)
      File.chmod(mode, target)
    end
  end

  def diff(*)
    git('add', '--all')
    git('diff', '--cached', '--binary', *).tap { git('reset', '--quiet', '--hard') }
  end

  def git(*args, chdir: @dir, stdin: '')
    stdout, stderr, status = Open3.capture3('git', *args, chdir:, stdin_data: stdin)
    raise "git #{args.join(' ')}: #{stderr}" unless status.success?

    stdout
  end
end
