# frozen_string_literal: true

require_relative "outcome"
require_relative "plain_red_rabbit"
require_relative "red_rabbit_text"
require_relative "removed_bodies"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      class Instrumenter
        class Holding < Data.define(:node, :plain)
          def self.all(red_rabbit, nodes, heredocs)
            bodies = RemovedBodies.of(heredocs, red_rabbit)
            nodes.map { |node| new(node:, plain: PlainRedRabbit.of(red_rabbit, bodies, node.location)) }
          end

          def outcome(source, valid, syntax)
            text = RedRabbitText.new(source, plain, node, syntax).text if valid
            Outcome.new(red_rabbit: plain.red_rabbit, node:, text:, valid:)
          end

          def parsed_outcome(source, syntax)
            outcome(source, plain.valid?(source, syntax), syntax)
          end

          # @dynamic node, plain
        end
      end
    end
  end
end
