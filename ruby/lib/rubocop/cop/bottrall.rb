# frozen_string_literal: true

# The `Bottrall/` cop department.
module RuboCop::Cop::Bottrall
end

require_relative 'bottrall/leading_comments'
require_relative 'bottrall/prose_comments'
require_relative 'bottrall/test_mapping'
require_relative 'bottrall/ambient_state'
require_relative 'bottrall/data_define'
require_relative 'bottrall/describe_sigil'
require_relative 'bottrall/enumerator_shapes'
require_relative 'bottrall/header_comment'
require_relative 'bottrall/multiple_assertions'
require_relative 'bottrall/no_argument_mutation'
require_relative 'bottrall/no_history_comments'
require_relative 'bottrall/no_inheritance'
require_relative 'bottrall/no_method_shadowing'
require_relative 'bottrall/no_mocking'
require_relative 'bottrall/no_test_comments'
require_relative 'bottrall/rbs_inline_form'
require_relative 'bottrall/require_disable_reason'
require_relative 'bottrall/require_test_file'
require_relative 'bottrall/test_order'
