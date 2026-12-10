# frozen_string_literal: true

require_relative "../../shared_kernel/protocol/run_messages/error"
require_relative "../cleanup/temporary_folders"
require_relative "output_files"

module PokaYokeMutation
  module Orchestrator
    module Isolation
      class ParentFolder
        GONE = "The fork parent ended before it read what pym gave it to fork.\n%<errors>s"
        private_constant(:GONE)

        def initialize(path, folders = Cleanup::TemporaryFolders.new)
          @path = path
          @folders = folders
        end

        def gone
          SharedKernel::Protocol::RunMessages::Error.new(format(GONE, errors: tail).chomp)
        end

        def tail
          OutputFiles.new(@path).tail("parent")
        end

        def remove
          @folders.remove_quietly(@path)
          nil
        end
      end
    end
  end
end
