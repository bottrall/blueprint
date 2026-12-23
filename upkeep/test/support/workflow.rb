# frozen_string_literal: true

require 'yaml'

module Workflow
  extend self

  def load(name) = YAML.load_file(File.expand_path("../../../.github/workflows/#{name}.yml", __dir__))
end
