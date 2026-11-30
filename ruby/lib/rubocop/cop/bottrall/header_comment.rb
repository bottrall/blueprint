# frozen_string_literal: true

class RuboCop::Cop::Bottrall::HeaderComment < RuboCop::Cop::Base
  MSG = 'Put the why at the line it explains. ' \
        'A why about the whole method goes on the first line inside it, not above it: ' \
        'rbs-inline copies a comment above a method into sig/generated. ' \
        "#{RuboCop::Cop::Bottrall::ProseComments::REFACTOR_HINT}".freeze #: String

  # @rbs node: RuboCop::AST::DefNode
  # @rbs return: void
  def on_def(node)
    prose = RuboCop::Cop::Bottrall::ProseComments.of(header(node.first_line))
    return if prose.empty?

    add_offense(prose.fetch(0).source_range.join(prose.fetch(-1).source_range))
  end
  # @dynamic on_defs
  alias on_defs on_def

  private

  # @rbs line: Integer
  # @rbs return: Array[Parser::Source::Comment]
  def header(line)
    RuboCop::Cop::Bottrall::LeadingComments.of(processed_source, line).reverse
  end
end
