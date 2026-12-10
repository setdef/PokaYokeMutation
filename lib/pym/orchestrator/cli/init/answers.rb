# frozen_string_literal: true

require_relative("../choice")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Init
        class Answers < Data.define(:test_runner, :reporters)
          def options
            { testRunner: test_runner, reporters: }
          end

          def description
            %(the test runner "#{test_runner}" and #{named_reporters})
          end

          private def named_reporters
            reporters.empty? ? "no reporters" : "the reporters #{Choice.listed(reporters, 'and')}"
          end

          # @dynamic test_runner, reporters
        end
      end
    end
  end
end
