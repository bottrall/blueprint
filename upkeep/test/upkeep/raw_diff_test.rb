# frozen_string_literal: true

require 'test_helper'

describe Upkeep::RawDiff do
  describe '.parse' do
    it 'reads the modes and path of each change' do
      diff = ":100644 100755 1a2b 3c4d M\0app.rb\0:000000 160000 0000 5e6f A\0my docs\0"

      expected = [
        Upkeep::RawDiff::Change.new(old_mode: '100644', new_mode: '100755', path: 'app.rb'),
        Upkeep::RawDiff::Change.new(old_mode: '000000', new_mode: '160000', path: 'my docs')
      ]

      assert_equal expected, Upkeep::RawDiff.parse(diff)
    end
  end
end
