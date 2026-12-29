# frozen_string_literal: true

require_relative("../../../shared_kernel/verification/project")
require_relative("../../../shared_kernel/verification/project/ruby")
require_relative("../../../shared_kernel/verification/project/search_path")
require_relative("../../log")
require_relative("assembly")
require_relative("ruby_lookup")
require_relative("served_runs")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Verify
        class Assembler
          FORKS = Process.respond_to?(:fork)
          private_constant(:FORKS)

          def initialize(root, env:, forks: FORKS, pipeline: nil, find_ruby: finding(root, env))
            # The project's Ruby and PATH are looked up only as a verification starts, so that a command
            # that doesn't verify never reads the variables that hold them.
            @assembling = lambda do
              # Joined before the command starts any process, so that every process is in the job. Loaded
              # here, because loading it loads Fiddle on Windows, and only a verification starts processes.
              require_relative("../../../shared_kernel/generic/processes/job/system")
              SharedKernel::Generic::Processes::Job::SYSTEM.join
              search_path = SharedKernel::Verification::Project::SearchPath.of(env)
              project = SharedKernel::Verification::Project.new(root:, ruby: find_ruby.call(search_path), search_path:)
              Assembly.new(project, env:, forks:, pipeline:)
            end
          end

          def call(config, streams, color)
            assembly.call(config, streams, color)
          end

          def served(stderr)
            ServedRuns.new(assembly, stderr)
          end

          private def finding(root, env)
            lambda do |search_path|
              SharedKernel::Verification::Project::Ruby.of(env) || RubyLookup.new(root, search_path).call
            end
          end

          private def assembly
            @assembling.call
          end
        end
      end
    end
  end
end
