# frozen_string_literal: true

$LOAD_PATH.unshift(File.expand_path('../lib', __dir__))

require 'json'
require 'upkeep'

command, *args = ARGV

decision =
  case command
  when 'attempt'
    meta, patch, previous_attempts = args
    Upkeep::AttemptOutcome.decide(
      meta: JSON.parse(File.read(meta)),
      patch_empty: File.empty?(patch),
      previous_attempts: Integer(previous_attempts),
      max_attempts: Integer(ENV.fetch('MAX_ATTEMPTS'))
    )
  when 'mechanical-patch'
    Upkeep::PatchReview.decide_mechanical(Upkeep::RawDiff.parse(File.binread(args.fetch(0))), repo: ENV.fetch('REPO'))
  when 'agent-patch'
    Upkeep::PatchReview.decide_agent(
      Upkeep::RawDiff.parse(File.binread(args.fetch(0))),
      repo: ENV.fetch('REPO'),
      safe_paths: Upkeep::SafePaths.parse(ENV.fetch('SAFE_PATHS'))
    )
  when 'merge'
    pull_request, fixer_files, tree = args
    Upkeep::MergeCheck.decide(
      pull_request: JSON.parse(File.read(pull_request)),
      fixer_files: File.binread(fixer_files).split("\0").uniq,
      modes: File.binread(tree).split("\0").to_h { |entry| entry.split(' ', 2).reverse },
      safe_paths: Upkeep::SafePaths.parse(ENV.fetch('SAFE_PATHS'))
    )
  when 'repositories'
    variables, repository = args
    Upkeep::RepositoryList.add(JSON.parse(variables), repository)
  else
    abort "decide.rb: unknown command #{command.inspect}"
  end

puts decision
