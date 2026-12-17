# frozen_string_literal: true

require "io/wait"
require "json"
require_relative "../../shared_kernel/generic/processes/pulse"
require_relative "../../shared_kernel/generic/processes/timer"
require_relative "../../shared_kernel/protocol/run_messages/error"
require_relative "../../shared_kernel/protocol/run_messages/retire"
require_relative "../cleanup/temporary_folders"
require_relative "not_ready"
require_relative "parent_end"
require_relative "parent_folder"
require_relative "parent_link"
require_relative "parent_pipes"
require_relative "parent_raised"

module PokaYokeMutation
  module Orchestrator
    module Isolation
      class ParentProcess
        GRACE_SECONDS = 10
        LOAD_SECONDS = SharedKernel::Generic::Processes::Timer::START_SECONDS
        public_constant(:GRACE_SECONDS, :LOAD_SECONDS)

        def initialize(child, pipes, folder, grace = GRACE_SECONDS, folders: Cleanup::TemporaryFolders.new)
          @child = child
          @link = ParentLink.new(pipes)
          @folder = ParentFolder.new(folder, folders)
          @grace = grace
        end

        def await_ready(seconds = LOAD_SECONDS, advice:)
          # The error takes the end of the parent's output before the owner's stop deletes it.
          error = load_error(seconds, advice) or return
          raise(error)
        end

        def give(run)
          hand("#{run.to_json}\n")
        end

        def retire
          hand(SharedKernel::Protocol::RunMessages::Retire::LINE)
        end

        def receive(pulse = SharedKernel::Generic::Processes::Pulse.silent)
          line = @link.next_line(pulse)
          ParentRaised.check(JSON.parse(line), @folder) if line
        rescue Errno::EPIPE
          raise(@folder.gone)
        end

        def stop
          ParentEnd.new(@child, @link.pipes, @grace).bring_about
        ensure
          @folder.remove
        end

        private def hand(line)
          @link.give(line)
          nil
        rescue Errno::EPIPE
          raise(@folder.gone)
        end

        private def load_error(seconds, advice)
          return NotReady.late(seconds, advice) unless @link.pipes.results.wait_readable(Float(seconds))

          NotReady.new(receive, @folder.tail).error
        end
      end
    end
  end
end
