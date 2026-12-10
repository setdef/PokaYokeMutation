# frozen_string_literal: true

require_relative "worker_process"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      class Instrumenter
        module Parsing
          class WorkerSet
            def initialize(command)
              @command = command
              @workers = []
            end

            def first(count)
              (count - @workers.size).times { @workers << WorkerProcess.start(@command) }
              @workers.first(count)
            end

            def stop
              @workers.each(&:stop)
              @workers = []
            end
          end
        end
      end
    end
  end
end
