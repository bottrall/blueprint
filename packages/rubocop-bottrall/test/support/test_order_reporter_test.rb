# frozen_string_literal: true

require 'test_helper'
require 'stringio'
require 'support/test_order_helper'

describe TestOrder::Reporter do
  include TestOrderHelper

  let(:io) { StringIO.new }

  let(:reporter) { TestOrder::Reporter.new(io, fixtures) }

  def report_on(describe, tests)
    tests.each.with_index(1) do |(name, body), index|
      reporter.prerecord(describe, spec_name(index, name))
      body.call
      reporter.record(nil)
    end
    reporter.report
    io.string
  end

  describe '#prerecord' do
    it 'traces nothing for a test it cannot locate' do
      assert_empty report_on(describe_class('totals'), 'adds the prices' => -> { TestOrderExample.total([1]) })
    end
  end

  describe '#report' do
    it 'passes over a test that never reaches its method' do
      tests = { 'adds the prices' => -> { TestOrderExample.total([1]) }, 'reaches nothing' => -> {} }

      assert_empty report_on(describe_class('.total', tests.keys), tests)
    end

    it 'prints the order the tests it traced should follow' do
      tests = { 'adds the prices' => -> { TestOrderExample.total([1, 2]) },
                'returns 0 for no prices' => -> { TestOrderExample.total([]) } }

      assert_includes report_on(describe_class('.total', tests.keys), tests),
                      "  line 7: returns 0 for no prices\n  line 9: adds the prices\n"
    end
  end

  describe '#passed?' do
    it 'never fails the run' do
      assert_predicate reporter, :passed?
    end
  end
end
