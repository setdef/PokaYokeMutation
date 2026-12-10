# frozen_string_literal: true

require_relative "../events/run_aborted"

module PokaYokeMutation
  module Orchestrator
    module Cleanup
      class LeftFolders
        LEFT = "Left the folder %<path>s: a signal stopped pym before it deleted the folder."
        private_constant(:LEFT)

        def initialize(folders, log)
          @folders = folders
          @log = log
        end

        def call(event)
          return unless event.is_a?(Events::RunAborted) && event.error.is_a?(SignalException)

          @folders.left.each { |path| @log.puts(format(LEFT, path:)) }
        end
      end
    end
  end
end
