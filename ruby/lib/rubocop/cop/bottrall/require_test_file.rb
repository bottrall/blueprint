# frozen_string_literal: true

class RuboCop::Cop::Bottrall::RequireTestFile < RuboCop::Cop::Base
  include RuboCop::Cop::RangeHelp

  MSG = 'This file defines methods but has no test — add `%<test>s`.'

  # @rbs return: void
  def on_new_investigation
    ast = processed_source.ast
    file = processed_source.file_path
    test = RuboCop::Cop::Bottrall::TestMapping.test_path(file)
    return unless ast && test && !fixture?(file) && defines_method?(ast) && !File.exist?(test)

    add_offense(source_range(processed_source.buffer, 1, 0), message: format(MSG, test: RuboCop::PathUtil.smart_path(test)))
  end

  # @rbs return: String
  def external_dependency_checksum
    Digest::SHA1.hexdigest(
      RuboCop::Cop::Bottrall::TestMapping.test_files(config.base_dir_for_path_parameters).join("\0")
    )
  end

  private

  # @rbs file: String
  # @rbs return: bool
  def fixture?(file)
    # Relative to the project, so a checkout that sits inside a test/ directory is still checked.
    %r{(\A|/)test/(.*/)?lib/}.match?(config.path_relative_to_config(file))
  end

  # @rbs ast: RuboCop::AST::Node
  # @rbs return: bool
  def defines_method?(ast)
    ast.each_node(:def, :defs).any?
  end
end
