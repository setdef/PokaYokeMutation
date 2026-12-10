# frozen_string_literal: true

require_relative "../../incremental/off"
require_relative "../../incremental/on"
require_relative "../../incremental/store"
require_relative "../../incremental/witness"
require_relative "../../verification/instrumenting"
require_relative "../../verification/older_ruby"

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Verify
        class Preparing
          attr_reader :project, :advice, :parser

          def initialize(project, log, advice:, parser:)
            @advice = advice
            @project = project
            @log = log
            @parser = parser
          end

          def notify_older_ruby
            Verification::OlderRuby.notify(@project.ruby.version, @log)
          end

          def instrumenting(config, target)
            Verification::Instrumenting.new(@project, config, @log, target)
          end

          def incremental(config)
            return Incremental::Off unless config.incremental

            evidence = -> (observed) { Incremental::Witness.new(config, @project, observed, parser: @parser).evidence }
            Incremental::On.new(Incremental::Store.new(@project.root, @log), config, @log, evidence)
          end

          # @dynamic project, advice, parser
        end
      end
    end
  end
end
