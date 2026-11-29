# frozen_string_literal: true

require 'minitest/autorun'
require 'minitest/spec'
require 'rubocop-bottrall'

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

  def investigate(source, config: {}, path: 'lib/example.rb', options: {})
    rubocop_config = RuboCop::Config.new(cop_class.badge.to_s => config)
    processed = RuboCop::ProcessedSource.new(source, RUBY_VERSION.to_f, path)
    # Parsing a disable directive reads the registry and config, and without
    # them the commissioner swallows the error and reports no offenses.
    processed.registry = RuboCop::Cop::Registry.global
    processed.config = rubocop_config
    cops = [cop_class.new(rubocop_config, options)]
    RuboCop::Cop::Commissioner.new(cops, RuboCop::Cop::Team.forces_for(cops)).investigate(processed)
  end
end
