# frozen_string_literal: true

# rbs_inline: enabled

module TraceSampler
  extend self

  # @rbs context: { env: Hash[String, untyped] }
  # @rbs return: bool
  def call(context)
    path = context.fetch(:env).fetch('PATH_INFO')
    path.start_with?('/api/') && path != '/api/up'
  end
end
