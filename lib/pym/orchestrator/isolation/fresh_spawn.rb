# frozen_string_literal: true

require_relative "../../shared_kernel/generic/processes/child_process"
require_relative "../../shared_kernel/protocol/child_environment"
require_relative "command"

module PokaYokeMutation
  module Orchestrator
    module Isolation
      class FreshSpawn
        def initialize(mode, directory, root, process, ruby:)
          @start = Command.for(ruby, mode, directory)
          @root = root
          @process = process
        end

        def call(environment, words, streams)
          argv = [*@start, *words]
          keeper_environment = SharedKernel::Protocol::ChildEnvironment.with
          SharedKernel::Generic::Processes::ChildProcess.started(keeper_environment, @process) do |group|
            @process.spawn(environment, *argv, { chdir: @root, **streams, **group.spawn_options })
          end
        end
      end
    end
  end
end
