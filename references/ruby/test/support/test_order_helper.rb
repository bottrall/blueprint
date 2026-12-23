# frozen_string_literal: true

require_relative '../fixtures/test_order/lib/test_order_example'

module TestOrderHelper
  def fixtures = File.expand_path('../fixtures/test_order', __dir__)

  def spec_name(index, name) = format('test_%<index>04d_%<name>s', index:, name:)

  def describe_class(
    desc,
    names = ['adds the prices'],
    file: "#{fixtures}/test/test_order_example_test.rb",
    superclass: Object
  )
    tests = names.map.with_index(1) { |name, index| "define_method(#{spec_name(index, name).inspect}) {}" }
    header = ["def self.desc = #{desc.inspect}", "def self.name = #{"TestOrderExample::#{desc}".inspect}"]
    Class.new(superclass).tap { |klass| klass.class_eval((header + tests).join("\n"), file, 1) }
  end
end
