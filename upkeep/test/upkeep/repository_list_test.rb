# frozen_string_literal: true

require 'test_helper'

describe Upkeep::RepositoryList do
  describe '.add' do
    def add(*repositories)
      variables = [
        { 'name' => 'OTHER', 'value' => 'other' },
        *repositories.map { |value| { 'name' => 'RENOVATE_REPOSITORIES', 'value' => value } }
      ]
      Upkeep::RepositoryList.add(variables, 'bottrall/example')
    end

    it "starts a list when the variable doesn't exist" do
      assert_equal 'bottrall/example', add
    end

    it 'keeps the list when it already has the repo' do
      assert_equal 'bottrall/example,bottrall/a', add('bottrall/example,bottrall/a')
    end

    it 'adds the repo after the existing ones' do
      assert_equal 'bottrall/example-2,bottrall/example', add('bottrall/example-2')
    end
  end
end
