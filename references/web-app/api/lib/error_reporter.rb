# frozen_string_literal: true

# rbs_inline: enabled

module ErrorReporter
  extend self

  # @rbs exception: Exception
  # @rbs env: Hash[String, untyped]
  # @rbs return: void
  def call(exception, env)
    Sentry.capture_exception(exception, tags: { request_id: env.fetch('skyward.request_id') })
  end
end
