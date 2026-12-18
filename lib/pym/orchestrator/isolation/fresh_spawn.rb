# frozen_string_literal: true

require_relative "../../shared_kernel/generic/processes/child_process"
require_relative "../../shared_kernel/generic/processes/host"
require_relative "../../shared_kernel/generic/processes/recorded_groups"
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
          spawned([environment, words], streams, SharedKernel::Generic::Processes::RecordedGroups.new(nil))
        end

        def gated(folder, command, output = File::NULL)
          ReleasePipe.opened { |input| started_in(folder, command, { in: input, out: output }) }
        end

        private def started_in(folder, command, standard)
          folder.started(standard) { |streams, recorded| spawned(command, streams, recorded) }
        end

        private def spawned(command, streams, recorded)
          environment, words = command
          argv = [*@start, *words]
          process = @host.process
          started(recorded) do |group|
            process.spawn(@path_environment.merge(environment), *argv, options(streams, group))
          end
        end

        private def options(streams, group)
          { chdir: @root, **streams, **group.spawn_options }
        end

        private def started(recorded, &)
          keeper_environment = SharedKernel::Protocol::ChildEnvironment.with
          SharedKernel::Generic::Processes::ChildProcess.started(keeper_environment, @host, recorded:, &)
        end
      end
    end
  end
end
