# frozen_string_literal: true

module Upkeep::PatchReview
  extend self

  FILE_MODES = [
    Upkeep::RawDiff::ABSENT,
    Upkeep::RawDiff::REGULAR,
    Upkeep::RawDiff::EXECUTABLE
  ].freeze #: Array[String]

  # @rbs changes: Array[Upkeep::RawDiff::Change]
  # @rbs return: String
  def decide_mechanical(changes)
    reason = mode_refusal(changes) || mechanical_refusal(changes)
    reason ? "refuse #{reason}" : 'push'
  end

  # @rbs changes: Array[Upkeep::RawDiff::Change]
  # @rbs repo: String
  # @rbs safe_paths: Array[Regexp]
  # @rbs return: String
  def decide_agent(changes, repo:, safe_paths:)
    paths = changes.map(&:path)
    reason = mode_refusal(changes) || path_refusal(paths, repo)
    return "refuse #{reason}" if reason

    Upkeep::SafePaths.cover?(safe_paths, paths) && !executable?(changes) ? 'push' : 'review'
  end

  private

  # @rbs changes: Array[Upkeep::RawDiff::Change]
  # @rbs return: String?
  def mode_refusal(changes)
    return if changes.all? { |change| ([change.old_mode, change.new_mode] - FILE_MODES).empty? }

    'the patch adds or changes something other than a regular file'
  end

  # @rbs paths: Array[String]
  # @rbs repo: String
  # @rbs return: String?
  def path_refusal(paths, repo)
    if paths.any? { |path| Upkeep::SafePaths.unusual?(path) }
      'the patch uses unusual file names'
    elsif paths.any? { |path| path.start_with?('.github/') }
      'the patch touches .github/'
    elsif repo == 'bottrall/workshop' && paths.any? { |path| path.start_with?('upkeep/') || path == 'default.json' }
      "the patch touches workshop's upkeep/ or default.json"
    end
  end

  # @rbs changes: Array[Upkeep::RawDiff::Change]
  # @rbs return: String?
  def mechanical_refusal(changes)
    if changes.map(&:path) != ['rbs_collection.lock.yaml']
      'a scripted fix may only change rbs_collection.lock.yaml'
    elsif executable?(changes)
      'a scripted fix may not make files executable'
    end
  end

  # @rbs changes: Array[Upkeep::RawDiff::Change]
  # @rbs return: bool
  def executable?(changes) = changes.any? { |change| change.new_mode == Upkeep::RawDiff::EXECUTABLE }
end
