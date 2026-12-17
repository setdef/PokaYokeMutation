# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Verify
        class Isolations
          CACHE = "pym-cache-"
          Opening = Data.define(:cache, :pulse)
          private_constant(:CACHE, :Opening)

          def initialize(project, forks:, advice:, folders: Isolation::RunFolders.new)
            @advice = advice
            @project = project
            @forks = forks
            @folders = folders
          end

          def open(sources, pulse)
            cache = temporary.make(CACHE)
            begin
              SharedKernel::Protocol::Cache.write(cache, sources)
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
            fresh(opening, Isolation::AheadLaunch.new(opening.cache, root, program:))
          end

          private def forking(opening)
            cache = opening.cache
            launch = Isolation::ParentLaunch.new(cache, root, folders: temporary, program:)
            Isolation::ForkPerRun.new(cache, root, launch, advice: @advice, pulse: opening.pulse)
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
            Isolation::Program.new(ruby: @project.ruby.path, search_path: @project.search_path)
          end
        end
      end
    end
  end
end
