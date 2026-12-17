# frozen_string_literal: true

require_relative "../../shared_kernel/generic/processes/child_process"
require_relative "../../shared_kernel/generic/processes/host"
require_relative "../../shared_kernel/protocol/child_environment"
require_relative "command"
require_relative "program"
require_relative "release_pipe"

module PokaYokeMutation
  module Orchestrator
    module Isolation
      class FreshSpawn
        def initialize(mode, directory, root, host, program:)
          @start = Command.for(program.ruby, mode, directory)
          @path_environment = program.environment
          @root = root
          @host = host
        end

        def call(environment, words, streams)
          argv = [*@start, *words]
          process = @host.process
          started(process) do |group|
            options = { chdir: @root, **streams, **group.spawn_options }
            process.spawn(@path_environment.merge(environment), *argv, options)
          end
        end

        def gated(folder, command)
          ReleasePipe.opened { |input| started_in(folder, command, input) }
        end

        private def started_in(folder, command, input)
          environment, words = command
          folder.started(input) { |streams| call(environment, words, streams) }
        end

        private def started(process, &)
          keeper_environment = SharedKernel::Protocol::ChildEnvironment.with
          SharedKernel::Generic::Processes::ChildProcess.started(keeper_environment, process, @host.system, &)
        end
      end
    end
  end
end
