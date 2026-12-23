# frozen_string_literal: true

require 'json'

class AnthropicConfig
  attr_accessor :client
end

module Riffer
  Config = Data.define(:anthropic)

  def self.config = @config ||= Config.new(anthropic: AnthropicConfig.new)
end

module Riffer::Providers
end

module Riffer::Providers::Anthropic
end

module Riffer::Providers::Anthropic::Client
  def self.new(**options) = options
end
