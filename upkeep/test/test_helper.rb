# frozen_string_literal: true

$LOAD_PATH.unshift(File.expand_path('../lib', __dir__))

require 'json'
require 'minitest/autorun'
require 'minitest/spec'
require 'support/workflow'
require 'upkeep'

Minitest::Spec.parallelize_me!
