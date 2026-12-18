# frozen_string_literal: true

require_relative("../../test_runner_advice")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Verify
        class Isolations
          CACHE = "pym-cache-"
          Opening = Data.define(:cache, :pulse)
          private_constant(:CACHE, :Opening)

          def initialize(project, forks:, folders: Isolation::RunFolders.new, limits: Isolation::WorkerLimits.new)
            @project = project
            @forks = forks
            @folders = folders
            @limits = limits
          end

          def open(contents, pulse)
            cache = temporary.make(CACHE)
            begin
              contents.write(cache)
              runtime, static = self.for(cache, pulse)
              yield(runtime, static)
            ensure
              temporary.remove(cache)
            end
          end

          def for(cache, pulse)
            opening = Opening.new(cache:, pulse:)
            [runtime(opening), fresh(opening)]
          end

          private def runtime(opening)
            return forking(opening) if @forks

            # Without fork, each red rabbit test still gets a process of its own, which loads the
            # project while the red rabbit tests before it run.
            fresh(opening, Isolation::AheadLaunch.new(opening.cache, root, limits: @limits, program:))
          end

          private def forking(opening)
            cache = opening.cache
            launch = Isolation::ParentLaunch.new(cache, root, folders: temporary, program:)
            Isolation::ForkPerRun.new(cache, root, launch, advice: TestRunnerAdvice, pulse: opening.pulse)
          end

          private def fresh(opening, launch = nil)
            cache = opening.cache
            launch ||= Isolation::FreshLaunch.new(cache, root, program:)
            Isolation::FreshProcesses.new(cache, root, launch, folders: @folders, pulse: opening.pulse)
          end

          private def temporary
            @folders.set
          end

          private def root
            @project.root
          end

          private def program
            Isolation::Program.of(@project)
          end
        end
      end
    end
  end
end
