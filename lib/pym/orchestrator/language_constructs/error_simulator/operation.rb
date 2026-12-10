# frozen_string_literal: true

require "prism"
require_relative "../source_code/strings"
require_relative "operator_site"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        class Operation < Data.define(:call, :receiver, :argument, :operator_loc)
          include OperatorSite

          def self.written(call)
            # Prism types each of these parts as optional, though a call written as an operator,
            # with no dot, always has them. A call built by hand can lack one, so the check is also
            # for the types.
            receiver = call.receiver
            argument = call.arguments&.arguments&.first
            operator_loc = call.message_loc
            new(call:, receiver:, argument:, operator_loc:) if receiver && argument && operator_loc
          end

          def string_operand?
            [receiver, argument].any? { |operand| SourceCode::Strings.literal?(operand) }
          end

          # @dynamic call, receiver, argument, operator_loc
        end
      end
    end
  end
end
