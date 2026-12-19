# frozen_string_literal: true

require 'test_helper'

describe RuboCop::Cop::Bottrall::RbsInlineForm do
  include CopHelper

  def cop_class = RuboCop::Cop::Bottrall::RbsInlineForm

  def messages(source) = offenses(source).map(&:message)

  def missing_tag(tag) = format(cop_class::MISSING_TAG_MSG, tag: tag)

  def missing_return = cop_class::MISSING_RETURN_MSG

  def unknown_tag(tag) = format(cop_class::UNKNOWN_TAG_MSG, tag: tag)

  def keyword(name) = format(cop_class::KEYWORD_MSG, name: name)

  it 'reads tags below a description' do
    assert_empty offenses(<<~RUBY)
      # Runs the job.
      #
      # @rbs name: String -- the job's name
      # @rbs return: void
      def run(name) = nil
    RUBY
  end

  it 'reads a tag with spaces before @rbs' do
    assert_empty offenses("#   @rbs return: void\ndef run = nil\n")
  end

  it 'ignores tags separated from the method by a blank line' do
    assert_equal [missing_return], messages("# @rbs return: void\n\ndef run = nil\n")
  end

  it 'ignores tags above a comment in another column' do
    assert_equal [missing_return], messages(<<~RUBY)
      class Job
      # @rbs return: void
        # Runs the job.
        def run = nil
      end
    RUBY
  end

  it 'ignores a tag trailing code on the line above' do
    assert_equal [missing_return], messages("LIMIT = 1 # @rbs return: void\ndef run = nil\n")
  end

  it 'does not read @rbs run into the next word as a tag' do
    assert_equal [missing_return], messages("# @rbsreturn: void\ndef run = nil\n")
  end

  it 'does not read embedded RBS as a tag' do
    assert_equal [missing_return], messages("# @rbs! type id = Integer\ndef run = nil\n")
  end

  it 'ignores an @rbs line that is not a tag or method type' do
    assert_empty offenses("# @rbs %a{pure}\n# @rbs return: void\ndef run = nil\n")
  end

  it 'reads a tag for a parameter named skip' do
    assert_empty offenses("# @rbs skip: bool\n# @rbs return: void\ndef run(skip) = nil\n")
  end

  it 'skips a method marked skip' do
    assert_empty offenses("# @rbs skip\n#: (String) -> void\ndef run(out) = nil\n")
  end

  %w[out unchecked as yields].each do |name|
    it "flags a parameter named #{name}" do
      assert_equal [keyword(name)], messages("# @rbs return: void\ndef run(#{name}) = nil\n")
    end
  end

  %w[in return self].each do |name|
    it "flags a keyword parameter named #{name}" do
      assert_equal [keyword(name)], messages("# @rbs return: void\ndef run(#{name}:) = nil\n")
    end
  end

  it 'does not read a tag for a keyword-named parameter as naming no parameter' do
    assert_equal [keyword('out')],
                 messages("# @rbs out: String\n# @rbs return: void\ndef run(out) = nil\n")
  end

  it 'allows a parameter whose name starts with a keyword' do
    assert_empty offenses("# @rbs output: String\n# @rbs return: void\ndef run(output) = nil\n")
  end

  it 'flags a tag naming no parameter' do
    assert_equal [unknown_tag('name')],
                 messages("# @rbs name: String\n# @rbs return: void\ndef run = nil\n")
  end

  it 'flags a named block tag on an anonymous block' do
    assert_equal [unknown_tag('&build'), missing_tag('&')],
                 messages("# @rbs &build: () -> void\n# @rbs return: void\ndef run(&) = nil\n")
  end

  it 'allows a tag for an anonymous block' do
    assert_empty offenses("# @rbs &: () -> void\n# @rbs return: void\ndef run(&) = nil\n")
  end

  it 'allows a bare block tag on a method that yields' do
    assert_empty offenses("# @rbs &: () -> void\n# @rbs return: void\ndef run = yield\n")
  end

  it 'flags a named block tag on a method that yields' do
    assert_equal [unknown_tag('&block')],
                 messages("# @rbs &block: () -> void\n# @rbs return: void\ndef run = yield\n")
  end

  it 'allows a tag for every kind of parameter' do
    assert_empty offenses(<<~RUBY)
      # @rbs name: String
      # @rbs count: Integer
      # @rbs *rest: Symbol
      # @rbs force: bool
      # @rbs retries: Integer
      # @rbs **opts: untyped
      # @rbs &block: () -> void
      # @rbs return: void
      def run(name, count = 1, *rest, force:, retries: 3, **opts, &block) = nil
    RUBY
  end

  it 'needs no tags on an overriding method' do
    assert_empty offenses("# @rbs override\ndef run(name) = nil\n")
  end

  it 'flags a #: method type' do
    assert_equal [cop_class::COLON_METHOD_TYPE_MSG], messages("#: (String) -> void\ndef run(name) = nil\n")
  end

  it 'flags a #: method type on a generic method' do
    assert_equal [cop_class::COLON_METHOD_TYPE_MSG], messages("#: [T] (T) -> T\ndef run(value) = value\n")
  end

  it 'flags a whole-method annotation on a method the tags can type' do
    assert_equal [cop_class::METHOD_TYPE_MSG], messages("# @rbs (String name) -> void\ndef run(name) = nil\n")
  end

  { '->' => "-> void\ndef run = nil\n", '{' => "{ () -> void } -> void\ndef run = yield\n",
    '...' => "...\ndef run(...) = nil\n" }.each do |start, rest|
    it "flags a whole-method annotation that starts with #{start}" do
      assert_equal [cop_class::METHOD_TYPE_MSG], messages("# @rbs #{rest}")
    end
  end

  it 'allows a whole-method annotation on a generic method' do
    assert_empty offenses("# @rbs [T] (T value) -> Array[T]\ndef wrap(value) = [value]\n")
  end

  it 'allows a whole-method annotation on an overloaded method' do
    assert_empty offenses("# @rbs () { (R) -> void } -> self | () -> Enumerator[R, self]\ndef each(&) = self\n")
  end

  it 'allows a whole-method annotation whose overloads continue on the lines below' do
    assert_empty offenses("# @rbs () { (R) -> void } -> self\n#    | () -> Enumerator[R, self]\ndef each(&) = self\n")
  end

  it 'flags a whole-method annotation whose only | is inside a type' do
    assert_equal [cop_class::METHOD_TYPE_MSG],
                 messages("# @rbs (String | Integer name) -> (String | nil)\ndef run(name) = nil\n")
  end

  it 'flags #: method types on an overloaded method' do
    assert_equal [cop_class::COLON_METHOD_TYPE_MSG] * 2,
                 messages("#: () { (R) -> void } -> self\n#: () -> Enumerator[R, self]\ndef each(&) = self\n")
  end

  it 'allows a whole-method annotation on a method with a _-named parameter' do
    assert_empty offenses("# @rbs (String _prompt) -> void\ndef ask(_prompt) = nil\n")
  end

  it 'flags a _-named parameter outside a whole-method annotation' do
    assert_equal [format(cop_class::UNDERSCORE_MSG, name: '_prompt')],
                 messages("# @rbs _prompt: String\n# @rbs return: void\ndef ask(_prompt) = nil\n")
  end

  it 'flags an untagged parameter' do
    assert_equal [missing_tag('name')], messages("# @rbs return: void\ndef run(name) = nil\n")
  end

  it 'names a splat by its sigil' do
    assert_equal [missing_tag('*rest')], messages("# @rbs return: void\ndef run(*rest) = nil\n")
  end

  it 'names an anonymous double splat by its sigil alone' do
    assert_equal [missing_tag('**')], messages("# @rbs return: void\ndef run(**) = nil\n")
  end

  it 'needs no tag for forwarded arguments' do
    assert_empty offenses("# @rbs return: void\ndef run(...) = nil\n")
  end

  it 'flags a method without a return tag' do
    assert_equal [missing_return], messages("def run = nil\n")
  end

  it 'flags a singleton method without a return tag' do
    assert_equal [missing_return], messages("def self.run = nil\n")
  end

  it 'explains how to tag a parameter' do
    assert_equal ['Add `# @rbs name: Type` above the method: rbs-inline types an untagged parameter `untyped`.'],
                 messages("# @rbs return: void\ndef run(name) = nil\n")
  end
end
