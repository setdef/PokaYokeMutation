# frozen_string_literal: true

require_relative "../cleanup/temporary_folders"
require_relative "../log"
require_relative "fresh_folder"

module PokaYokeMutation
  module Orchestrator
    module Isolation
      class RunFolders
        attr_reader :log, :set

        def initialize(log: Log.new($stderr), set: Cleanup::TemporaryFolders.new)
          @log = log
          @set = set
        end

        def fresh
          FreshFolder.made(log: @log, folders: @set)
        end

        # @dynamic log, set
      end
    end
  end
end
