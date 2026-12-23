# frozen_string_literal: true

module Upkeep::MergeCheck
  extend self

  BLOCKING_LABELS = %w[major needs-human deps-review].freeze #: Array[String]
  PASSING_RESULTS = %w[SUCCESS NEUTRAL SKIPPED].freeze #: Array[String]

  # @rbs labels: Array[String]
  # @rbs checks: Array[Hash[String, untyped]]
  # @rbs fixer_files: Array[String]
  # @rbs modes: Hash[String, String]
  # @rbs safe_paths: Array[Regexp]
  # @rbs return: String
  def decide(labels:, checks:, fixer_files:, modes:, safe_paths:)
    reason = label_reason(labels) || file_reason(fixer_files, modes, safe_paths) || check_reason(checks)
    reason ? "skip #{reason}" : 'merge'
  end

  private

  # @rbs labels: Array[String]
  # @rbs return: String?
  def label_reason(labels)
    blocking = labels & BLOCKING_LABELS
    "it's labelled #{blocking.join(' and ')}" if blocking.any?
  end

  # @rbs fixer_files: Array[String]
  # @rbs modes: Hash[String, String]
  # @rbs safe_paths: Array[Regexp]
  # @rbs return: String?
  def file_reason(fixer_files, modes, safe_paths)
    if fixer_files.empty?
      'it has no fixer commits; Renovate merges it'
    elsif !Upkeep::SafePaths.cover?(safe_paths, fixer_files)
      "the fixer's changes go beyond the safe paths"
    elsif (modes.values_at(*fixer_files) - [Upkeep::RawDiff::REGULAR]).any?
      "the fixer's changes leave a file executable or not a regular file"
    end
  end

  # @rbs checks: Array[Hash[String, untyped]]
  # @rbs return: String?
  def check_reason(checks)
    unpassed = checks.map { |check| check['state'] || check['conclusion'] } - PASSING_RESULTS
    "#{unpassed.size} checks haven't passed" if unpassed.any?
  end
end
