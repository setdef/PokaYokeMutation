# frozen_string_literal: true

require_relative "../../shared_kernel/protocol/run_messages/message"
require_relative "../../shared_kernel/protocol/run_messages/unloaded"
require_relative "../../shared_kernel/verification/green_rabbit_test_result"
require_relative "../../shared_kernel/verification/poka_yoke"
require_relative "../../shared_kernel/verification/poka_yoke_result"

module PokaYokeMutation
  module Orchestrator
    module Isolation
      class Messages
        def self.parse(text)
          # A last line with no line break is one that the process didn't finish writing. select and
          # map, not filter_map, which would drop a line of null or false: such a line is no
          # message, and has to end the messages.
          whole = text.each_line.select { |line| line.end_with?("\n") }
          new(whole.map { |line| SharedKernel::Protocol::RunMessages::Message.object(line) })
        end

        def initialize(objects)
          @values = []
          # The messages up to the first one that isn't a message, because
          # nothing after it can be trusted to be what the process wrote.
          objects.all? { |object| kept?(SharedKernel::Protocol::RunMessages::Message.read(object)) }
        end

        def results
          @values.filter_map { |value| value.is_a?(SharedKernel::Verification::PokaYokeResult) && value }
        end

        def failure
          results.find { |result| result.status == "failed" }
        end

        def ended?
          @values.include?(true)
        end

        def poka_yokes_started?
          @values.any?(SharedKernel::Verification::PokaYoke)
        end

        def error
          errors = @values.filter_map { |value| value.is_a?(String) && value }
          errors.first
        end

        def unloaded
          unusable = @values.filter_map { |value| value.is_a?(SharedKernel::Protocol::RunMessages::Unloaded) && value }
          unusable.first
        end

        def found
          found = @values.filter_map { |value| value.is_a?(SharedKernel::Verification::GreenRabbitTestResult) && value }
          found.first
        end

        def unfinished
          poka_yokes = @values.filter_map { |value| value.is_a?(SharedKernel::Verification::PokaYoke) && value }
          started = poka_yokes.last
          started unless results.any? { |result| result.poka_yoke == started }
        end

        private def kept?(value)
          return false unless value

          @values << value
          true
        end
      end
    end
  end
end
