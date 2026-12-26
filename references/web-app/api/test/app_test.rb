# frozen_string_literal: true

require 'test_helper'

describe 'App' do
  describe 'GET /api/up' do
    it 'mounts the health API' do
      assert_equal 200, Skyward::API::Test.client(App).get('/api/up').status
    end
  end
end
