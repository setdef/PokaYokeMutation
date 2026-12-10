# frozen_string_literal: true

require_relative "../../shared_kernel/protocol/run_messages/error"
require_relative "../../shared_kernel/protocol/run_messages/exited"
require_relative "../verdict"
require_relative "messages"

module PokaYokeMutation
  module Orchestrator
    module Isolation
      class Flight
        KINDS = %w[message exited].freeze
        UNKNOWN_KIND = "The fork parent wrote %<kind>s about %<child>s, where it writes only \"message\" or \"exited\"."
        NOT_AN_ENDING = "The fork parent wrote an ending for %<child>s that isn't a JSON object."
        public_constant(:KINDS)
        private_constant(:UNKNOWN_KIND, :NOT_AN_ENDING)

        attr_reader :run

        def self.judged(run)
          new(run) { |messages, ending| yield(Verdict.new(run, messages, ending).result) }
        end

        def initialize(run, &landing)
          @run = run
          @landing = landing
          @objects = []
        end

        def receive(object)
          kind, value = object.first
          return ending(value) if kind == "exited"

          record(kind, value)
          nil
        end

        def land(ending)
          @landing.call(Messages.new(@objects), ending)
          nil
        end

        private def record(kind, value)
          unless kind == "message"
            raise(SharedKernel::Protocol::RunMessages::Error, format(UNKNOWN_KIND, kind: kind.inspect, child:))
          end

          @objects << value
        end

        private def ending(value)
          raise(SharedKernel::Protocol::RunMessages::Error, format(NOT_AN_ENDING, child:)) unless value.is_a?(Hash)

          SharedKernel::Protocol::RunMessages::Exited.from_h(value).ending
        end

        private def child
          "the child for #{JSON.generate(@run.relay_key)}"
        end

        # @dynamic run
      end
    end
  end
end
