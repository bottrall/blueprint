# frozen_string_literal: true

require 'test_helper'

describe TraceSampler do
  def sampled?(path) = TraceSampler.call({ env: { 'PATH_INFO' => path } })

  describe '.call' do
    it "skips the web app's files" do
      refute sampled?('/assets/main.js')
    end

    it 'skips the health check' do
      refute sampled?('/api/up')
    end

    it "traces the API's requests" do
      assert sampled?('/api/users/me')
    end
  end
end
