# frozen_string_literal: true

require 'fileutils'
require 'tmpdir'

desc 'Install the gem signatures rbs_collection.lock.yaml locks, and migrate the development database'
task :setup do
  sh 'rbs collection install'
  sh 'skyward migrate'
end

desc 'Regenerate sig/generated from the inline annotations in the app'
task :generate do
  FileUtils.rm_rf('sig/generated')
  FileUtils.mkdir_p('sig/generated')
  sh 'rbs-inline', '--output=sig/generated', *Dir['*.rb'], 'lib', 'modules', verbose: false
end

namespace :rbs do
  desc 'Fail if a sig/manual file has no counterpart in the app (a file or a Zeitwerk namespace directory)'
  task :lint_manual do
    stale = Dir['sig/manual/**/*.rbs'].reject do |file|
      app_path = file.delete_prefix('sig/manual/').delete_suffix('.rbs')
      [app_path, "lib/#{app_path}"].any? { |path| File.exist?("#{path}.rb") || Dir.exist?(path) }
    end
    abort "sig/manual files without a counterpart in the app: #{stale.join(', ')}" unless stale.empty?
  end
end

namespace :skyward do
  desc 'Check sig/generated is current, boot the app on a freshly migrated database, and type-check it with Steep'
  task :check do
    FileUtils.mkdir_p('tmp')
    Dir.mktmpdir('skyward-check', 'tmp') do |dir|
      database = { 'DATABASE_URL' => "sqlite://#{File.expand_path('check.sqlite3', dir)}" }
      sh database, 'skyward migrate'
      sh database, 'skyward check'
    end
  end
end

desc 'Check the signatures and the RBS collection are current, lint the signatures, then type-check'
task typecheck: %w[rbs:collection_check rbs:lint_manual rbs:lint_data rbs:lint_tags skyward:check]
