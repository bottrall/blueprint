# frozen_string_literal: true

token_file = ENV.fetch('ANTHROPIC_TOKEN_FILE', nil)

if token_file
  base_url = ENV.fetch('ANTHROPIC_BASE_URL', nil)

  Riffer.config.anthropic.client = lambda do
    token = File.read(token_file).strip
    raise "#{token_file} holds no Anthropic access token" if token.empty?

    options = { api_key: token, base_url: base_url }.compact
    Riffer::Providers::Anthropic::Client.new(**options)
  end
end
