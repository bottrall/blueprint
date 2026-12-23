# frozen_string_literal: true

require 'test_helper'

describe 'renovate.yml' do
  let(:env) { Workflow.load('renovate').dig('jobs', 'renovate', 'steps').last.fetch('env') }
  let(:package_manager_settings) { JSON.parse(env.fetch('RENOVATE_CUSTOM_ENV_VARIABLES')) }
  let(:preset) { JSON.parse(File.read(File.expand_path('../../../default.json', __dir__))) }
  let(:minimum_release_age_days) { preset.fetch('minimumReleaseAge')[/\A(\d+) days\z/, 1].to_i }

  def allowed?(command) = JSON.parse(env.fetch('RENOVATE_ALLOWED_COMMANDS')).any? { |pattern| command.match?(pattern) }

  it "never discovers repos itself, because this repo's logs are public and would name every repo the App can see" do
    refute_includes env, 'RENOVATE_AUTODISCOVER'
  end

  it "ignores only the fixer's scripted commits, because it stops managing a branch with other commits" do
    scripted_author = File.read(File.expand_path('../../scripts/publish.sh', __dir__))[/^MECHANICAL_EMAIL="(.+)"$/, 1]

    assert_equal [scripted_author], JSON.parse(env.fetch('RENOVATE_GIT_IGNORED_AUTHORS'))
  end

  it 'refuses a command with another one after it' do
    refute allowed?('bundle lock --update rake; env')
  end

  it 'allows every command the preset runs' do
    commands = preset.fetch('packageRules').flat_map { |rule| rule.dig('postUpgradeTasks', 'commands') || [] }

    assert_empty(commands.map { |command| command.gsub('{{{depName}}}', 'rubocop-bottrall') }.reject { allowed?(it) })
  end

  it "holds Bundler to the preset's release age, because Renovate can't for lock file maintenance's indirect updates" do
    assert_equal minimum_release_age_days, package_manager_settings.fetch('BUNDLE_COOLDOWN').to_i
  end

  it "holds pnpm to the preset's release age, because Renovate can't for lock file maintenance's indirect updates" do
    minutes = package_manager_settings.fetch('pnpm_config_minimum_release_age').to_i

    assert_equal minimum_release_age_days * 24 * 60, minutes
  end

  it 'has pnpm trust the lockfile, because it otherwise fails on young releases already in it' do
    assert_equal 'true', package_manager_settings.fetch('pnpm_config_trust_lockfile')
  end
end
