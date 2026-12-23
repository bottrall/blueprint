# frozen_string_literal: true

require 'test_helper'

describe Upkeep::MergeCheck do
  describe '.decide' do
    let(:passed) { { 'conclusion' => 'SUCCESS' } }

    def decide(labels: [], checks: [], fixer_files: ['Gemfile.lock'], modes: { 'Gemfile.lock' => '100644' })
      labels = labels.map { |name| { 'name' => name } }
      pull_request = { 'labels' => labels, 'statusCheckRollup' => checks }
      Upkeep::MergeCheck.decide(pull_request:, fixer_files:, modes:, safe_paths: [/^Gemfile\.lock$/])
    end

    %w[major needs-human deps-review].each do |label|
      it "skips a PR labelled #{label}" do
        assert_equal "skip it's labelled #{label}", decide(labels: ['dependencies', label])
      end
    end

    it 'leaves a PR without fixer commits to Renovate' do
      assert_equal 'skip it has no fixer commits; Renovate merges it', decide(fixer_files: [])
    end

    it 'skips fixer changes outside the safe paths' do
      assert_equal "skip the fixer's changes go beyond the safe paths", decide(fixer_files: %w[Gemfile.lock app.rb])
    end

    it 'skips a file the fixer made executable' do
      assert_match(/\Askip .*executable/, decide(modes: { 'Gemfile.lock' => '100755' }))
    end

    it 'skips while a check is running' do
      assert_equal "skip 1 checks haven't passed", decide(checks: [passed, { 'conclusion' => '' }])
    end

    it 'skips when a commit status failed' do
      assert_equal "skip 1 checks haven't passed", decide(checks: [passed, { 'state' => 'FAILURE' }])
    end

    it 'merges when every check and commit status passed, was neutral or was skipped' do
      conclusions = %w[SUCCESS NEUTRAL SKIPPED].map { |conclusion| { 'conclusion' => conclusion } }

      assert_equal 'merge', decide(checks: [*conclusions, { 'state' => 'SUCCESS' }])
    end

    it 'merges when the fixer only deleted files' do
      assert_equal 'merge', decide(modes: { 'app.rb' => '100755' })
    end
  end
end
