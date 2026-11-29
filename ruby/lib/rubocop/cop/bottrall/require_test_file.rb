# frozen_string_literal: true

class RuboCop::Cop::Bottrall::RequireTestFile < RuboCop::Cop::Base
  include RuboCop::Cop::RangeHelp

  MSG = 'This file defines methods but has no test — add `%<test>s`.'

  def on_new_investigation
    test = RuboCop::Cop::Bottrall::TestMapping.test_path(processed_source.file_path)
    return unless processed_source.ast && test && defines_method? && !File.exist?(test)

    add_offense(source_range(processed_source.buffer, 1, 0), message: format(MSG, test: RuboCop::PathUtil.smart_path(test)))
  end

  def external_dependency_checksum
    Digest::SHA1.hexdigest(
      RuboCop::Cop::Bottrall::TestMapping.test_files(config.base_dir_for_path_parameters).join("\0")
    )
  end

  private

  def defines_method?
    processed_source.ast.each_node(:def, :defs).any?
  end
end
