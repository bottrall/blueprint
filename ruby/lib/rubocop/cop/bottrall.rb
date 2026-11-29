# frozen_string_literal: true

# The `Bottrall/` cop department.
module RuboCop::Cop::Bottrall
end

require_relative 'bottrall/data_define'
require_relative 'bottrall/multiple_assertions'
require_relative 'bottrall/no_argument_mutation'
require_relative 'bottrall/no_inheritance'
require_relative 'bottrall/no_mocking'
require_relative 'bottrall/rbs_inline_form'
require_relative 'bottrall/require_disable_reason'
