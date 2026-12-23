# frozen_string_literal: true

module Upkeep::SafePaths
  extend self

  # @rbs text: String
  # @rbs return: Array[Regexp]
  def parse(text) = text.lines(chomp: true).reject { |line| line.strip.empty? }.map { |line| Regexp.new(line) }

  # @rbs path: String
  # @rbs return: bool
  def unusual?(path) = path.match?(/[^ -~]|["\\]/)

  # @rbs safe_paths: Array[Regexp]
  # @rbs paths: Array[String]
  # @rbs return: bool
  def cover?(safe_paths, paths)
    paths.all? { |path| !unusual?(path) && safe_paths.any? { |safe_path| path.match?(safe_path) } }
  end
end
