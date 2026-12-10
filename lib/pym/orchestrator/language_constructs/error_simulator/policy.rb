# frozen_string_literal: true

require_relative "../error_simulator"
require_relative "permits/directives"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        class Policy
          PERMIT_REASON = 'Ignored under a deviation permit: the permit option lists "%<name>s".'
          private_constant(:PERMIT_REASON)

          attr_reader :log

          def initialize(log:, fallbacks: FALLBACKS, permitted: [], directives: Permits::Directives.none(log:))
            @fallbacks = fallbacks
            @permitted = permitted
            @directives = directives
            @log = log
          end

          def reading(directives)
            self.class.new(fallbacks: @fallbacks, permitted: @permitted, directives:, log: @log)
          end

          def fallback?(candidate)
            @fallbacks.include?(candidate.construct_errors)
          end

          def reason(candidate)
            @directives.reason(candidate) || by_option(candidate.construct_name)
          end

          private def by_option(name)
            format(PERMIT_REASON, name:) if @permitted.include?(name)
          end

          # @dynamic log
        end
      end
    end
  end
end
