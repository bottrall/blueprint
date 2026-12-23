# frozen_string_literal: true

require 'yaml'

module Workflow
  extend self

  def load(name) = YAML.load_file(File.join(ScriptRunner::UPKEEP, "../.github/workflows/#{name}.yml"))
end
