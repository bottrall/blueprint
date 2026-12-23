# frozen_string_literal: true

module Upkeep::RepositoryList
  extend self

  # @rbs variables: Array[Hash[String, String]]
  # @rbs repository: String
  # @rbs return: String
  def add(variables, repository)
    current = variables.find { |variable| variable.fetch('name') == 'RENOVATE_REPOSITORIES' }
    value = current ? current.fetch('value') : ''
    (value.split(',') | [repository]).join(',')
  end
end
