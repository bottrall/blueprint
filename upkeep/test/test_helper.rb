# frozen_string_literal: true

require 'minitest/autorun'
require 'minitest/spec'
require 'support/git_repo'
require 'support/script_runner'
require 'support/workflow'
require 'tempfile'

Minitest::Spec.parallelize_me!
