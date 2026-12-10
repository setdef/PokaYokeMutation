# frozen_string_literal: true

require "prism"
require_relative "../source_code/strings"
require_relative "operator_site"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        class Prefix < Data.define(:call, :receiver, :operator_loc)
          include OperatorSite

          def self.written(call)
            # Prism types the receiver and the operator as optional, though a call written as a
            # prefix operator, with no dot, always has them. A call built by hand can lack one, so
            # the check is also for the types.
            receiver = call.receiver
            operator_loc = call.message_loc
            new(call:, receiver:, operator_loc:) if receiver && operator_loc
          end

          def string_sign?
            %i[-@ +@].include?(operator) && SourceCode::Strings.literal?(receiver)
          end

          # @dynamic call, receiver, operator_loc
        end
      end
    end
  end
end
