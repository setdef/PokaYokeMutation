# frozen_string_literal: true

require_relative "../cleanup/temporary_folders"
require_relative "launch_pipe"
require_relative "output_files"
require_relative "parent_pipes"
require_relative "parent_process"

module PokaYokeMutation
  module Orchestrator
    module Isolation
      class LaunchSite
        attr_reader :folder

        def initialize(folders = Cleanup::TemporaryFolders.new)
          @folders = folders
          @runs, @results = LaunchPipe.pair
          @folder = folders.make("pym-fork-")
        end

        def descriptor
          @results.writer.fileno.to_s
        end

        def started_by(spawn, environment, words)
          spawn.call(environment, [*words, descriptor, folder], redirects)
        end

        def redirects
          _, err = OutputFiles.new(@folder).paths("parent")
          results = @results.writer
          { :in => @runs.reader, :out => File::NULL, :err => err, results => results }
        end

        def launch
          # Once the process has started, only building its ParentProcess is left, which raises
          # nothing. The caller defers signals around the launch and around taking the parent, so it
          # holds the process however the launch ends.
          parent(yield(self))
        rescue
          remove
          raise
        ensure
          [@runs.reader, @results.writer].each(&:close)
        end

        def remove
          [@runs.writer, @results.reader].each(&:close)
          @folders.remove_quietly(@folder)
        end

        private def parent(child)
          ParentProcess.new(child, kept_pipes, @folder, folders: @folders)
        end

        private def kept_pipes
          ParentPipes.new(commands: @runs.writer, results: @results.reader)
        end

        # @dynamic folder
      end
    end
  end
end
