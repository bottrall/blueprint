# frozen_string_literal: true

require 'test_helper'

describe RuboCop::Cop::Bottrall::AmbientState do
  include CopHelper

  def cop_class = RuboCop::Cop::Bottrall::AmbientState

  def in_method(body) = "def call\n  #{body}\nend\n"

  describe 'the clock' do
    it 'allows a time built from its arguments' do
      assert_empty offenses(in_method('Time.at(0)'))
    end

    it 'allows now on an injected clock' do
      assert_empty offenses(in_method('clock.now'))
    end

    it 'flags Time.now' do
      assert_equal [2], offense_lines(in_method('Time.now'))
    end

    it 'flags a top-level-qualified Time.now' do
      assert_equal [2], offense_lines(in_method('::Time.now'))
    end

    it 'flags Time.now with a zone' do
      assert_equal [2], offense_lines(in_method("Time.now(in: 'UTC')"))
    end

    it 'flags Date.today' do
      assert_equal [2], offense_lines(in_method('Date.today'))
    end
  end

  describe 'ENV and ObjectSpace' do
    it 'allows a namespaced constant named ENV' do
      assert_empty offenses(in_method("Config::ENV['HOME']"))
    end

    it 'allows a class under ObjectSpace, which holds no process-wide state' do
      assert_empty offenses(in_method('@reloaders = ObjectSpace::WeakKeyMap.new'))
    end

    it 'flags ENV[]' do
      assert_equal [2], offense_lines(in_method("ENV['HOME']"))
    end

    it 'flags ENV.fetch' do
      assert_equal [2], offense_lines(in_method("ENV.fetch('HOME')"))
    end

    it 'flags a top-level-qualified ENV' do
      assert_equal [2], offense_lines(in_method("::ENV['HOME']"))
    end

    it 'flags ObjectSpace' do
      assert_equal [2], offense_lines(in_method('ObjectSpace.each_object(Class)'))
    end
  end

  describe 'global variables' do
    it 'allows a frame-local special variable' do
      assert_empty offenses(in_method('$ERROR_INFO.message'))
    end

    it 'flags $stdout' do
      assert_equal [2], offense_lines(in_method("$stdout.puts 'done'"))
    end

    it 'flags $stderr' do
      assert_equal [2], offense_lines(in_method("$stderr.puts 'failed'"))
    end

    it 'flags reading any other global variable' do
      assert_equal [2], offense_lines(in_method('$LOADED_FEATURES.size'))
    end

    it 'flags assigning a global variable' do
      assert_equal [2], offense_lines(in_method('$verbose = true'))
    end
  end

  describe 'EntryPoints' do
    def entry_points = { 'EntryPoints' => ['lib/my_gem/cli.rb'] }

    it 'allows a file listed in EntryPoints' do
      assert_empty offenses(in_method('Time.now'), config: entry_points, path: 'lib/my_gem/cli.rb')
    end

    it 'flags a file not listed in EntryPoints' do
      assert_equal [2], offense_lines(in_method('Time.now'), config: entry_points, path: 'lib/my_gem/report.rb')
    end
  end

  describe 'where it is read' do
    it 'allows a positional parameter default' do
      assert_empty offenses("def call(now = Time.now)\nend\n")
    end

    it 'allows a keyword parameter default' do
      assert_empty offenses("def initialize(env: ENV)\nend\n")
    end

    it 'allows a block parameter default inside a method' do
      assert_empty offenses(in_method('->(now = Time.now) { now }'))
    end

    it 'allows a read outside any method' do
      assert_empty offenses("HOME = ENV.fetch('HOME')\n")
    end

    it 'flags a read in a singleton method' do
      assert_equal [2], offense_lines("def self.call\n  Time.now\nend\n")
    end

    it 'flags a read in a block inside a method' do
      assert_equal [2], offense_lines(in_method('items.map { Time.now }'))
    end
  end
end
