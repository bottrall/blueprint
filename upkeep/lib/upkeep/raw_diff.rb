# frozen_string_literal: true

module Upkeep::RawDiff
  extend self

  ABSENT = '000000'
  REGULAR = '100644'
  EXECUTABLE = '100755'

  Change = Data.define(
    :old_mode, #: String
    :new_mode, #: String
    :path #: String
  )

  # @rbs diff: String
  # @rbs return: Array[Change]
  def parse(diff)
    diff.split("\0").each_slice(2).map do |entry|
      modes = entry.fetch(0).delete_prefix(':').split
      Change.new(old_mode: modes.fetch(0), new_mode: modes.fetch(1), path: entry.fetch(1))
    end
  end
end
