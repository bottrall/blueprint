# frozen_string_literal: true

# rbs_inline: enabled

class HealthAPI < Skyward::API
  get '/up', to: :show, summary: 'Report that the app is up.'

  # @rbs return: { status: "ok" }
  def show = { status: 'ok' }
end
