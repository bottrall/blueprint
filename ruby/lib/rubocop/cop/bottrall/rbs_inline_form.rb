# frozen_string_literal: true

# rbs-inline types a method from the comment block ending on the line above its
# `def`, and silently types `untyped` whatever it can't read there. This cop
# holds each method to the form it reads, as `agents/ruby-typing.md` states it.
class RuboCop::Cop::Bottrall::RbsInlineForm < RuboCop::Cop::Base
  DOC_STYLE = 'one `# @rbs name: Type` per parameter and `# @rbs return: Type`'
  COLON_METHOD_TYPE_MSG = "Replace the `#:` method type with #{DOC_STYLE}, or with `# @rbs (...) -> Type` " \
                          'for a generic method or one with a `_`-named parameter.'.freeze
  METHOD_TYPE_MSG = "Replace the whole-method `# @rbs (...) -> Type` with #{DOC_STYLE}: only a generic " \
                    'method or one with a `_`-named parameter takes it.'.freeze
  UNDERSCORE_MSG = 'rbs-inline ignores a `# @rbs %<name>s:` tag and types `%<name>s` `untyped`: annotate the ' \
                   'whole method with `# @rbs (...) -> Type` instead.'
  MISSING_TAG_MSG = 'Add `# @rbs %<tag>s: Type` above the method: rbs-inline types an untagged parameter `untyped`.'
  MISSING_RETURN_MSG = 'Add `# @rbs return: Type` above the method: rbs-inline types an untagged return `untyped`.'
  UNKNOWN_TAG_MSG = 'The method has no parameter `%<tag>s`: name the tag after a parameter as the `def` writes ' \
                    'it (`*`, `**` or `&` alone for an anonymous one), or delete it.'
  KEYWORD_MSG = 'Rename `%<name>s`: rbs-inline reads it in a `# @rbs` tag as an RBS keyword and types the ' \
                'parameter `untyped`.'

  # The parameter names rbs-inline's tokenizer reads as keywords that can't
  # start a parameter tag. The other keywords (`skip`, `inherits`, `override`,
  # `use`, `generic`, `module`, `class`) still tag a parameter when followed by
  # `:`.
  KEYWORDS = %i[as in out return self unchecked yields].freeze
  TYPED_PARAMS = %i[arg optarg kwarg kwoptarg restarg kwrestarg blockarg].freeze
  SIGILS = { restarg: '*', kwrestarg: '**', blockarg: '&' }.freeze

  # `@rbs!` embeds RBS rather than annotating the method.
  ANNOTATION = /\A#\s*@rbs(?![!\w])\s*(?<body>.*)/
  PARAM_TAG = /\A(?<tag>(?:\*\*?|&)(?:[a-z]\w*)?|[a-z]\w*)\s*:/
  KINDS = {
    return: /\Areturn\s*:/,
    tag: PARAM_TAG,
    method_type: /\A(?:\(|->|\{|\[|\.\.\.)/,
    skip: /\Askip\b/,
    override: /\Aoverride\b/
  }.freeze

  def on_def(node)
    annotations = leading_comments(node).group_by { |comment| kind(comment) }
    return if annotations.key?(:skip)

    params = node.arguments.select { |param| TYPED_PARAMS.include?(param.type) }
    keyword_named, taggable = params.partition { |param| KEYWORDS.include?(param.name) }
    keyword_named.each { |param| add_offense(param, message: format(KEYWORD_MSG, name: param.name)) }
    flag_unknown_tags(annotations.fetch(:tag, []), params)
    check_form(node, annotations, taggable)
  end
  alias on_defs on_def

  private

  # rbs-inline's comment block: consecutive whole-line comments starting in
  # the same column, the last on the line above the `def`.
  def leading_comments(node)
    column = processed_source.comment_at_line(node.first_line - 1)&.loc&.column
    (1...node.first_line).reverse_each.lazy
      .map { |line| processed_source.comment_at_line(line) }
      .take_while { |comment| comment && comment.loc.column == column && whole_line?(comment) }
      .to_a
  end

  def whole_line?(comment)
    comment_line?(comment.source_range.source_line)
  end

  def kind(comment)
    return :colon_method_type if comment.text.start_with?('#:')

    body = body(comment)
    KINDS.find { |_, pattern| pattern.match?(body) }&.first if body
  end

  def body(comment)
    comment.text[ANNOTATION, :body]
  end

  def tag(comment)
    body(comment)[PARAM_TAG, :tag]
  end

  def tag_name(param)
    "#{SIGILS[param.type]}#{param.name}"
  end

  def flag_unknown_tags(tags, params)
    # A bare `&` tag types the block of a method that yields without naming it.
    names = ['&', *params.map { |param| tag_name(param) }]
    tags.reject { |comment| names.include?(tag(comment)) }
        .each { |comment| add_offense(comment, message: format(UNKNOWN_TAG_MSG, tag: tag(comment))) }
  end

  def check_form(node, annotations, params)
    # An overriding method takes its types from the method it overrides.
    return if annotations.key?(:override)

    underscored = params.select { |param| param.name.to_s.start_with?('_') }
    if annotations.key?(:colon_method_type)
      flag(annotations[:colon_method_type], COLON_METHOD_TYPE_MSG)
    elsif annotations.key?(:method_type)
      flag(annotations[:method_type], METHOD_TYPE_MSG) unless generic?(annotations[:method_type]) || underscored.any?
    elsif underscored.any?
      underscored.each { |param| add_offense(param, message: format(UNDERSCORE_MSG, name: param.name)) }
    else
      check_tags(node, annotations, params)
    end
  end

  def flag(comments, message)
    comments.each { |comment| add_offense(comment, message: message) }
  end

  def generic?(method_types)
    method_types.any? { |comment| body(comment).start_with?('[') }
  end

  def check_tags(node, annotations, params)
    tagged = annotations.fetch(:tag, []).map { |comment| tag(comment) }
    params.reject { |param| tagged.include?(tag_name(param)) }
          .each { |param| add_offense(param, message: format(MISSING_TAG_MSG, tag: tag_name(param))) }
    add_offense(node.loc.keyword.join(node.loc.name), message: MISSING_RETURN_MSG) unless annotations.key?(:return)
  end
end
