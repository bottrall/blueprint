# frozen_string_literal: true

require 'test_helper'

describe RuboCop::Cop::Bottrall::DataDefine do
  include CopHelper

  def cop_class = RuboCop::Cop::Bottrall::DataDefine

  def in_test(source) = offense_lines(source, path: 'test/example_test.rb')

  def messages(source, path: 'test/example_test.rb') = offenses(source, path:).map(&:message)

  def record = "module Shop::Orders\n  Line = Data.define(:sku)\nend\n"

  it 'allows an empty file' do
    assert_empty in_test('')
  end

  describe 'Data.define' do
    it 'allows typed members assigned to a bare constant in a module body' do
      assert_empty offense_lines(<<~RUBY)
        module Shop::Orders
          Line = Data.define(
            :sku, #: String
            :quantity #: Integer
          )
        end
      RUBY
    end

    it 'allows one assigned among other statements in a class body' do
      assert_empty in_test("class Shop\n  Line = Data.define(:sku)\n  def total = 0\nend\n")
    end

    it 'flags one assigned to a local' do
      assert_equal [2], in_test("module Shop\n  line = Data.define(:sku)\nend\n")
    end

    it 'flags one assigned in the compact Owner::Name form' do
      assert_equal [1], in_test("Shop::Line = Data.define(:sku)\n")
    end

    it 'says a record in the compact Owner::Name form goes under a module, not in a plain class' do
      assert_equal [cop_class::COMPACT_MSG], messages("Shop::Line = Data.define(:sku)\n")
    end

    it 'flags a compact Owner::Name form with untyped members in lib/ once' do
      assert_equal [1], offense_lines("Shop::Line = Data.define(:sku, :code)\n")
    end

    it 'names the untyped members of a compact Owner::Name form in the one message' do
      message = "#{cop_class::COMPACT_MSG} #{format(cop_class::ANNOTATION_MSG, members: '`:sku`, `:code`')}"

      assert_equal [message], messages("Shop::Line = Data.define(:sku, :code)\n", path: 'lib/shop.rb')
    end

    it 'treats a top-level-qualified constant as misplaced, not namespaced' do
      assert_equal ["#{cop_class::PLACEMENT_MSG} #{cop_class::PLAIN_CLASS_MSG}"],
                   messages("::Line = Data.define(:sku)\n")
    end

    it 'flags one assigned at the top level' do
      assert_equal [1], in_test("Line = Data.define(:sku)\n")
    end

    it 'flags one built and used inline' do
      assert_equal [1], in_test("Data.define(:sku).new(sku: 'a')\n")
    end

    it 'says where to assign it' do
      assert_equal ["#{cop_class::PLACEMENT_MSG} #{cop_class::PLAIN_CLASS_MSG}"], messages("Line = Data.define(:sku)\n")
    end

    it 'flags a top-level-qualified Data.define' do
      assert_equal [cop_class::RECEIVER_MSG], messages("module Shop\n  Line = ::Data.define(:sku)\nend\n")
    end

    it 'flags a block' do
      source = "module Shop\n  Line = Data.define(:sku) do\n    def code = sku.upcase\n  end\nend\n"

      assert_equal ["#{cop_class::BLOCK_MSG} #{cop_class::PLAIN_CLASS_MSG}"], messages(source)
    end

    it 'flags an empty block' do
      assert_equal [2], in_test("module Shop\n  Line = Data.define(:sku) {}\nend\n")
    end

    it 'flags a member that is not a symbol' do
      assert_equal ["#{cop_class::MEMBER_MSG} #{cop_class::PLAIN_CLASS_MSG}"],
                   messages("module Shop\n  Line = Data.define('sku')\nend\n")
    end

    it 'flags a splatted member list' do
      assert_equal [2], in_test("module Shop\n  Line = Data.define(*FIELDS)\nend\n")
    end

    it 'allows members without types outside lib/' do
      assert_empty in_test("module Shop\n  Line = Data.define(:sku, :quantity)\nend\n")
    end

    it 'checks members in a lib/ directory below the config directory' do
      assert_equal [2], offense_lines("module Shop\n  Line = Data.define(:sku)\nend\n", path: 'gems/shop/lib/shop.rb')
    end

    it 'checks members in lib/ of one not assigned to a constant within its own lines' do
      assert_equal [2], offense_lines("module Shop\n  line = Data.define(\n    :sku #: String\n  )\nend\n")
    end

    it 'flags a member in lib/ typed on the line the assignment starts' do
      assert_equal [2], offense_lines("module Shop\n  Line = Data.define(:sku) #: String\nend\n")
    end

    it 'flags a member in lib/ typed on the line the assignment ends' do
      source = "module Shop\n  Line = Data.define(\n    :sku, #: String\n    :code) #: String\nend\n"

      assert_equal [2], offense_lines(source)
    end

    it 'allows a member in lib/ typed on the opening line of a call below its constant' do
      source = "module Shop\n  Line =\n    Data.define(:sku, #: String\n      :code #: String\n    )\nend\n"

      assert_empty offense_lines(source)
    end

    it 'flags members in lib/ that share a typed line' do
      assert_equal [2], offense_lines("module Shop\n  Line = Data.define(\n    :sku, :code #: String\n  )\nend\n")
    end

    it 'flags a member in lib/ without a type' do
      assert_equal [2], offense_lines("module Shop\n  Line = Data.define(\n    :sku\n  )\nend\n")
    end

    it 'flags a member in lib/ whose comment is not a type' do
      assert_equal [2], offense_lines("module Shop\n  Line = Data.define(\n    :sku # the stock code\n  )\nend\n")
    end

    it 'says how to type a member' do
      source = "module Shop\n  Line = Data.define(:sku)\nend\n"
      message = "#{format(cop_class::ANNOTATION_MSG, members: '`:sku`')} #{cop_class::PLAIN_CLASS_MSG}"

      assert_equal [message], messages(source, path: 'lib/shop.rb')
    end

    it 'flags untyped members in lib/ once' do
      assert_equal [2], offense_lines("module Shop\n  Line = Data.define(:sku, :code)\nend\n")
    end

    it 'names every untyped member in its message' do
      source = "module Shop\n  Line = Data.define(\n    :sku, #: String\n    :code,\n    :quantity\n  )\nend\n"
      message = "#{format(cop_class::ANNOTATION_MSG, members: '`:code`, `:quantity`')} #{cop_class::PLAIN_CLASS_MSG}"

      assert_equal [message], messages(source, path: 'lib/shop.rb')
    end

    it 'names every problem of one Data.define in one message' do
      message = [cop_class::RECEIVER_MSG, cop_class::PLACEMENT_MSG, cop_class::MEMBER_MSG, cop_class::BLOCK_MSG,
                 cop_class::PLAIN_CLASS_MSG].join(' ')

      assert_equal [message], messages("line = ::Data.define('sku') {}\n")
    end
  end

  describe 'Struct' do
    it 'flags Struct.new' do
      assert_equal [cop_class::STRUCT_MSG], messages("module Shop\n  Line = Struct.new(:sku)\nend\n")
    end

    it 'flags a top-level-qualified Struct.new' do
      assert_equal [1], in_test("Line = ::Struct.new(:sku)\n")
    end
  end

  describe 'behaviour added to a record' do
    it 'flags class_eval' do
      assert_equal [cop_class::BEHAVIOUR_MSG], messages("#{record}Shop::Orders::Line.class_eval { def code = sku }\n")
    end

    it 'flags include' do
      assert_equal [4], in_test("#{record}Shop::Orders::Line.include(Comparable)\n")
    end

    it 'flags extend' do
      assert_equal [4], in_test("#{record}Shop::Orders::Line.extend(Forwardable)\n")
    end

    it 'flags prepend' do
      assert_equal [4], in_test("#{record}Shop::Orders::Line.prepend(Logging)\n")
    end

    it 'flags define_method' do
      assert_equal [4], in_test("#{record}Shop::Orders::Line.define_method(:code) { sku }\n")
    end

    it 'flags a bare name looked up from inside its owner' do
      assert_equal [3], in_test("module Shop::Orders\n  Line = Data.define(:sku)\n  Line.include(Comparable)\nend\n")
    end

    it 'flags a partly qualified name looked up from an enclosing module' do
      source = "module Shop\n  module Orders\n    Line = Data.define(:sku)\n  end\n  Orders::Line.include(Comparable)\nend\n"

      assert_equal [5], in_test(source)
    end

    it 'flags a record defined with a block' do
      source = "module Shop\n  Line = Data.define(:sku) {}\n  Line.include(Comparable)\nend\n"

      assert_equal [2, 3], in_test(source)
    end

    it 'allows a record in another module with the same name' do
      assert_empty in_test("#{record}module Billing\n  Line.include(Comparable)\nend\n")
    end

    it 'allows including into a constant that is not a record' do
      assert_empty in_test("#{record}Shop::Orders::Invoice.include(Comparable)\n")
    end

    it 'allows an include with no receiver' do
      assert_empty in_test("module Shop\n  Line = Data.define(:sku)\n  include Comparable\nend\n")
    end

    it 'ignores a constant from a multiple assignment' do
      assert_empty in_test("A, B = 1, 2\nA.include(Comparable)\n")
    end
  end

  describe 'a record reopened as a class' do
    it 'flags a reopen in the same module' do
      assert_equal [cop_class::BEHAVIOUR_MSG], messages("#{record}module Shop::Orders\n  class Line; end\nend\n")
    end

    it 'flags a reopen by qualified name' do
      assert_equal [4], in_test("#{record}class Shop::Orders::Line; end\n")
    end

    it 'flags a reopen by top-level-qualified name' do
      assert_equal [5], in_test("#{record}module Billing\n  class ::Shop::Orders::Line; end\nend\n")
    end

    it 'says a reopen that holds a record makes the record a namespace' do
      source = "#{record}class Shop::Orders::Line\n  Part = Data.define(:code)\nend\n"

      assert_equal [cop_class::NAMESPACE_MSG], messages(source)
    end

    it 'allows a class with the same name in a nested module' do
      assert_empty in_test("#{record}module Shop::Orders\n  module Admin\n    class Line; end\n  end\nend\n")
    end
  end
end
