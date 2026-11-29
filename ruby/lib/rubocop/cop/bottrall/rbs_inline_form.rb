# frozen_string_literal: true

# rbs-inline types a method from the comment block ending on the line above its
# `def`, and silently types `untyped` whatever it can't read there.
class RuboCop::Cop::Bottrall::RbsInlineForm < RuboCop::Cop::Base
  DOC_STYLE = 'one `# @rbs name: Type` per parameter and `# @rbs return: Type`'
  COLON_METHOD_TYPE_MSG = "Replace the `#:` method type with #{DOC_STYLE}, or with `# @rbs (...) -> Type` " \
                          'for a generic method or one with a `_`-named parameter.'.freeze #: String
  METHOD_TYPE_MSG = "Replace the whole-method `# @rbs (...) -> Type` with #{DOC_STYLE}: only a generic " \
                    'method or one with a `_`-named parameter takes it.'.freeze #: String
  UNDERSCORE_MSG = 'rbs-inline ignores a `# @rbs %<name>s:` tag and types `%<name>s` `untyped`: annotate the ' \
                   'whole method with `# @rbs (...) -> Type` instead.'
  MISSING_TAG_MSG = 'Add `# @rbs %<tag>s: Type` above the method: rbs-inline types an untagged parameter `untyped`.'
  MISSING_RETURN_MSG = 'Add `# @rbs return: Type` above the method: rbs-inline types an untagged return `untyped`.'
  UNKNOWN_TAG_MSG = 'The method has no parameter `%<tag>s`: name the tag after a parameter as the `def` writes ' \
                    'it (`*`, `**` or `&` alone for an anonymous one), or delete it.'
  KEYWORD_MSG = 'Rename `%<name>s`: rbs-inline reads it in a `# @rbs` tag as an RBS keyword and types the ' \
                'parameter `untyped`.'

  # The parameter names rbs-inline's tokenizer reads as keywords that can't
  # start a parameter tag. Its other keywords still tag a parameter when a `:`
  # follows them.
  KEYWORDS = %i[as in out return self unchecked yields].freeze #: Array[Symbol]
  TYPED_PARAMS = %i[arg optarg kwarg kwoptarg restarg kwrestarg blockarg].freeze #: Array[Symbol]
  SIGILS = { restarg: '*', kwrestarg: '**', blockarg: '&' }.freeze #: Hash[Symbol, String]

  # `@rbs!` embeds RBS rather than annotating the method.
  ANNOTATION = /\A#\s*@rbs(?![!\w])\s*(?<body>.*)/
  PARAM_TAG = /\A(?<tag>(?:\*\*?|&)(?:[a-z]\w*)?|[a-z]\w*)\s*:/
  KINDS = {
    return: /\Areturn\s*:/,
    tag: PARAM_TAG,
    generic: /\A\[/,
    method_type: /\A(?:\(|->|\{|\.\.\.)/,
    skip: /\Askip\b/,
    override: /\Aoverride\b/
  }.freeze #: Hash[Symbol, Regexp]

  # @rbs node: RuboCop::AST::DefNode
  # @rbs return: void
  def on_def(node)
    annotations = leading_comments(node).group_by { |comment| kind(comment) }
    return if annotations.key?(:skip)

    params = node.arguments.each_child_node(*TYPED_PARAMS).to_a #: Array[RuboCop::AST::ArgNode]
    keyword_named, taggable = params.partition { |param| KEYWORDS.include?(param.name) }
    keyword_named.each { |param| add_offense(param, message: format(KEYWORD_MSG, name: param.name)) }
    flag_unknown_tags(annotations.fetch(:tag, []), params)
    check_form(node, annotations, taggable)
  end
  # @dynamic on_defs
  alias on_defs on_def

  private

  # @rbs node: RuboCop::AST::DefNode
  # @rbs return: Array[Parser::Source::Comment]
  def leading_comments(node)
    # rbs-inline reads consecutive whole-line comments starting in the same
    # column, the last on the line above the `def`.
    column = processed_source.comment_at_line(node.first_line - 1)&.loc&.column
    RuboCop::Cop::Bottrall::LeadingComments.of(processed_source, node.first_line)
                                           .take_while { |comment| comment.loc.column == column }
  end

  # @rbs comment: Parser::Source::Comment
  # @rbs return: Symbol?
  def kind(comment)
    return :colon_method_type if comment.text.start_with?('#:')

    annotation = body(comment)
    KINDS.find { |_, pattern| pattern.match?(annotation) }&.first if annotation
  end

  # @rbs comment: Parser::Source::Comment
  # @rbs return: String?
  def body(comment)
    comment.text[ANNOTATION, :body]
  end

  # @rbs comment: Parser::Source::Comment
  # @rbs return: String
  def tag(comment)
    # Only a comment `kind` sorted as a tag reaches here, so it has a body and a tag.
    annotation = body(comment) #: String
    annotation[PARAM_TAG, :tag] #: String
  end

  # @rbs param: RuboCop::AST::ArgNode
  # @rbs return: String
  def tag_name(param)
    "#{SIGILS[param.type]}#{param.name}"
  end

  # @rbs tags: Array[Parser::Source::Comment]
  # @rbs params: Array[RuboCop::AST::ArgNode]
  # @rbs return: void
  def flag_unknown_tags(tags, params)
    # A bare `&` tag types the block of a method that yields without naming it.
    names = ['&', *params.map { |param| tag_name(param) }]
    tags.reject { |comment| names.include?(tag(comment)) }
        .each { |comment| add_offense(comment, message: format(UNKNOWN_TAG_MSG, tag: tag(comment))) }
  end

  # @rbs node: RuboCop::AST::DefNode
  # @rbs annotations: Hash[Symbol?, Array[Parser::Source::Comment]]
  # @rbs params: Array[RuboCop::AST::ArgNode]
  # @rbs return: void
  def check_form(node, annotations, params)
    # An overriding method takes its types from the method it overrides.
    return if annotations.key?(:override)
    return flag(annotations.fetch(:colon_method_type), COLON_METHOD_TYPE_MSG) if annotations.key?(:colon_method_type)
    # A generic method takes the whole-method form.
    return if annotations.key?(:generic)

    underscored = params.select { |param| param.name.to_s.start_with?('_') }
    if annotations.key?(:method_type)
      flag(annotations.fetch(:method_type), METHOD_TYPE_MSG) unless underscored.any?
    elsif underscored.any?
      underscored.each { |param| add_offense(param, message: format(UNDERSCORE_MSG, name: param.name)) }
    else
      check_tags(node, annotations, params)
    end
  end

  # @rbs comments: Array[Parser::Source::Comment]
  # @rbs message: String
  # @rbs return: void
  def flag(comments, message)
    comments.each { |comment| add_offense(comment, message: message) }
  end

  # @rbs node: RuboCop::AST::DefNode
  # @rbs annotations: Hash[Symbol?, Array[Parser::Source::Comment]]
  # @rbs params: Array[RuboCop::AST::ArgNode]
  # @rbs return: void
  def check_tags(node, annotations, params)
    tagged = annotations.fetch(:tag, []).map { |comment| tag(comment) }
    params.reject { |param| tagged.include?(tag_name(param)) }
          .each { |param| add_offense(param, message: format(MISSING_TAG_MSG, tag: tag_name(param))) }
    add_offense(node.loc.keyword.join(node.loc.name), message: MISSING_RETURN_MSG) unless annotations.key?(:return)
  end
end
