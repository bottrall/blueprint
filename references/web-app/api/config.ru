# frozen_string_literal: true

require_relative 'app'

use Sentry::Rack::CaptureExceptions
run App
