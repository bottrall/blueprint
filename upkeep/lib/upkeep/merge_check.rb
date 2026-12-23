# frozen_string_literal: true

module Upkeep::MergeCheck
  extend self

  BLOCKING_LABELS = %w[major needs-human deps-review].freeze #: Array[String]
  PASSING_CONCLUSIONS = %w[SUCCESS NEUTRAL SKIPPED].freeze #: Array[String]

  # @rbs pull_request: Hash[String, untyped]
  # @rbs fixer_files: Array[String]
  # @rbs modes: Hash[String, String]
  # @rbs safe_paths: Array[Regexp]
  # @rbs return: String
  def decide(pull_request:, fixer_files:, modes:, safe_paths:)
    reason = label_reason(pull_request.fetch('labels')) ||
             file_reason(fixer_files, modes, safe_paths) ||
             check_reason(pull_request.fetch('statusCheckRollup'))
    reason ? "skip #{reason}" : 'merge'
  end

  private

  # @rbs labels: Array[Hash[String, String]]
  # @rbs return: String?
  def label_reason(labels)
    blocking = labels.map { |label| label.fetch('name') } & BLOCKING_LABELS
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
    elsif (modes.values_at(*fixer_files) - ['100644']).any?
      "the fixer's changes leave a file executable or not a regular file"
    end
  end

  # @rbs checks: Array[Hash[String, untyped]]
  # @rbs return: String?
  def check_reason(checks)
    passed = checks.count { |check| check['state'] == 'SUCCESS' || PASSING_CONCLUSIONS.include?(check['conclusion']) }
    unpassed = checks.size - passed
    "#{unpassed} checks haven't passed" if unpassed.positive?
  end
end
