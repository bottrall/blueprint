# frozen_string_literal: true

require 'test_helper'

describe Upkeep::SafePaths do
  let(:safe_paths) { [/^Gemfile\.lock$/, %r{^sig/.*\.rbs$}] }

  describe '.parse' do
    it 'fails when a safe path is not a valid regex' do
      assert_raises(RegexpError) { Upkeep::SafePaths.parse("^Gemfile\\.lock$\n[\n") }
    end

    it 'reads one regex per line, skipping blank ones' do
      assert_equal safe_paths, Upkeep::SafePaths.parse("^Gemfile\\.lock$\n  \n\n^sig/.*\\.rbs$\n")
    end
  end

  describe '.unusual?' do
    ["app\n.rb", "app\t.rb", 'app".rb', 'app\\.rb', 'café.rb'.b].each do |path|
      it "is true for #{path.inspect}" do
        assert Upkeep::SafePaths.unusual?(path)
      end
    end

    it 'is false for a plain path with a space' do
      refute Upkeep::SafePaths.unusual?('.github/my docs/a-b_c.rb')
    end
  end

  describe '.cover?' do
    it 'is false for a path with a safe line inside its name' do
      refute Upkeep::SafePaths.cover?(safe_paths, ["evil.rb\nGemfile.lock"])
    end

    it 'is false when one path matches no safe path' do
      refute Upkeep::SafePaths.cover?(safe_paths, %w[Gemfile.lock app.rb])
    end

    it 'is false when there are no safe paths' do
      refute Upkeep::SafePaths.cover?([], ['Gemfile.lock'])
    end

    it 'is true when every path matches a safe path' do
      assert Upkeep::SafePaths.cover?(safe_paths, %w[Gemfile.lock sig/app.rbs])
    end
  end
end
