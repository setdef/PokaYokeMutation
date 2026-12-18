# frozen_string_literal: true

require "English"
require_relative "../../shared_kernel/generic/processes/output_pipe"
require_relative "../../shared_kernel/generic/processes/recorded_groups"
require_relative "../../shared_kernel/protocol/run_messages/message"
require_relative "../cleanup/temporary_folders"
require_relative "../log"
require_relative "messages"

module PokaYokeMutation
  module Orchestrator
    module Isolation
      class FreshFolder
        attr_reader :path

        def self.made(log: Log.new($stderr), folders: Cleanup::TemporaryFolders.new)
          new(folders.make("pym-run-"), log:, folders:)
        end

        def initialize(path, log: Log.new($stderr), folders: Cleanup::TemporaryFolders.new)
          @path = path
          @log = log
          @folders = folders
        end

        def paths(run)
          input = File.join(@path, "run")
          # Binary, because a text-mode write on Windows turns each LF into
          # CRLF.
          File.binwrite(input, run.to_json)
          [input, results_path, groups_path]
        end

        def groups_path
          File.join(@path, "groups")
        end

        def output_options(errors)
          # Nothing reads the process's standard output, so it goes nowhere. Its standard error goes
          # to the pipe, whose end an error message shows.
          { in: File::NULL, out: File::NULL, err: errors }
        end

        def started(standard = {})
          recorded = SharedKernel::Generic::Processes::RecordedGroups.new(groups_path)
          SharedKernel::Generic::Processes::OutputPipe.opened { |errors| yield(output_options(errors).merge(standard), recorded) }
        end

        def another
          FreshFolder.made(log: @log, folders: @folders)
        end

        def started?
          # The first line the process writes is its first poka-yoke's start, so
          # that line is all this reads.
          first = File.open(results_path, "rb", &:gets) if File.exist?(results_path)
          first ? SharedKernel::Protocol::RunMessages::Message.started?(first) : false
        end

        def polled?
          # A file wakes no select, so only a poll shows the start.
          true
        end

        def messages
          Messages.parse(results_text)
        end

        def remove
          # Forced, so that a file that can't be deleted doesn't keep the others.
          @folders.remove_quietly(@path)
          report_left
        end

        private def report_left
          return unless Dir.exist?(@path)

          # The forced delete hides why it failed, so a second delete that isn't forced raises the
          # reason.
          @folders.remove(@path)
        rescue SystemCallError
          # Forgotten once told here, so the warning about folders that a stopped verification left
          # doesn't name it again.
          @folders.forget(@path)
          @log.warn("Left the folder #{@path}: it couldn't be deleted (#{$ERROR_INFO})")
        end

        private def results_path
          File.join(@path, "results")
        end

        private def results_text
          results = results_path
          # A process that ended before it opened the file wrote nothing.
          File.exist?(results) ? File.read(results, mode: "rb", encoding: Encoding::UTF_8) : ""
        end

        # @dynamic path
      end
    end
  end
end
