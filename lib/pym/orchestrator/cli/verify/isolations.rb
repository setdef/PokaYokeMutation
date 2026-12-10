# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Verify
        class Isolations
          CACHE = "pym-cache-"
          private_constant(:CACHE)

          def initialize(project, forks:, advice:, folders: Isolation::RunFolders.new)
            @advice = advice
            @project = project
            @forks = forks
            @folders = folders
          end

          def open(sources)
            cache = temporary.make(CACHE)
            begin
              SharedKernel::Protocol::Cache.write(cache, sources)
              runtime, static = self.for(cache)
              yield(runtime, static)
            ensure
              temporary.remove(cache)
            end
          end

          def for(cache)
            [runtime(cache), fresh(cache)]
          end

          private def runtime(cache)
            return forking(cache) if @forks

            # Without fork, each red rabbit test still gets a process of its own, which loads the
            # project while the red rabbit tests before it run.
            fresh(cache, Isolation::AheadLaunch.new(cache, root, ruby:))
          end

          private def forking(cache)
            launch = Isolation::ParentLaunch.new(cache, root, folders: temporary, ruby:)
            Isolation::ForkPerRun.new(cache, root, launch, advice: @advice)
          end

          private def fresh(cache, launch = Isolation::FreshLaunch.new(cache, root, ruby:))
            Isolation::FreshProcesses.new(cache, root, launch, folders: @folders)
          end

          private def temporary
            @folders.set
          end

          private def root
            @project.root
          end

          private def ruby
            @project.ruby.path
          end
        end
      end
    end
  end
end
