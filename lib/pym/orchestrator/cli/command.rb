# frozen_string_literal: true

require_relative("../failures/raised")
require_relative("mistake")

module PokaYokeMutation
  module Orchestrator
    class CLI
      class Command
        include Failures::Raised

        def initialize(flags:, information:)
          @flags = flags
          @information = information
        end

        def call(words)
          informing(words) || execute(words)
        rescue Mistake
          usage_error(rescued.message)
        end

        private attr_reader(:flags)

        private def execute(_words)
          raise(NotImplementedError, "#{self.class} has to say what its words do.")
        end

        private def informing(words)
          return @information.page(flags.page(words)) if flags.help?(words)

          @information.version if words.include?("--version")
        end

        private def usage_error(message)
          @information.usage_error(flags.command, message)
        end

        # @dynamic flags
      end
    end
  end
end
