# frozen_string_literal: true

require 'minitest/autorun'
require 'minitest/spec'
require 'rubocop-bottrall'
require 'fileutils'
require 'tmpdir'

# Runs one cop over a source string and returns its offenses or its corrected source.
module CopHelper
  def offenses(...)
    investigate(...).offenses
  end

  def offense_lines(...)
    offenses(...).map(&:line)
  end

  def autocorrect(source, **)
    investigate(source, **, options: { autocorrect: true }).correctors.first&.rewrite || source
  end

  private

  def investigate(source, config: {}, path: 'lib/example.rb', options: {}, loaded_path: nil)
    rubocop_config = RuboCop::Config.new({ cop_class.badge.to_s => config }, loaded_path)
    processed = RuboCop::ProcessedSource.new(source, RUBY_VERSION.to_f, path)
    # Parsing a disable directive reads the registry and config, and without
    # them the commissioner swallows the error and reports no offenses.
    processed.registry = RuboCop::Cop::Registry.global
    processed.config = rubocop_config
    cops = [cop_class.new(rubocop_config, options)]
    RuboCop::Cop::Commissioner.new(cops, RuboCop::Cop::Team.forces_for(cops)).investigate(processed)
  end
end

# Writes file trees for cops that read other files. The including test defines `check`.
module FileTreeHelper
  def write(root, files)
    files.each do |path, content|
      FileUtils.mkdir_p(File.dirname(File.join(root, path)))
      File.write(File.join(root, path), content)
    end
  end

  def offense_lines_for(...)
    check(...).first.offenses.map(&:line)
  end

  def problems_for(...)
    check(...).first.then { |report| report.offenses + report.errors }
  end

  def root_config(root, exclude: [])
    RuboCop::Config.new(
      {
        'AllCops' => {
          'TargetRubyVersion' => RUBY_VERSION.to_f,
          'Exclude' => exclude.map { |pattern| File.join(root, pattern) }
        }
      },
      File.join(root, '.rubocop.yml')
    )
  end

  def checksum(root, **) = cop_class.new(root_config(root, **)).external_dependency_checksum

  def checksums(files, changes, **)
    Dir.mktmpdir do |root|
      write(root, files)
      before = checksum(root, **)
      write(root, changes)
      [before, checksum(root, **)]
    end
  end
end
