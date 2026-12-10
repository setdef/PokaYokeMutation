# frozen_string_literal: true

require_relative "branch"
require_relative "site"
require_relative "skip"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      class Instrumenter
        class Outcome < Data.define(:red_rabbit, :node, :text, :valid)
          def site
            return unless node && text

            location = node.location
            Site.new(
              start_offset: location.start_offset,
              end_offset: location.end_offset,
              branches: [Branch.new(id: red_rabbit.id, text:)]
            )
          end

          def skip
            return if text

            Skip.new(red_rabbit:, reason:)
          end

          def or_else
            site ? self : yield
          end

          private def reason
            return :no_switch_site unless node

            valid ? :no_one_line_form : :does_not_parse
          end

          # @dynamic red_rabbit, node, text, valid
        end
      end
    end
  end
end
