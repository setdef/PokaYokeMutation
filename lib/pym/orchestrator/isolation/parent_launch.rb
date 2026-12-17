# frozen_string_literal: true

require_relative "../cleanup/temporary_folders"
require_relative "command"
require_relative "fresh_spawn"
require_relative "launch_site"
require_relative "output_files"
require_relative "program"

module PokaYokeMutation
  module Orchestrator
    module Isolation
      class ParentLaunch
        def initialize(
          directory,
          root,
          host = SharedKernel::Generic::Processes::Host.running,
          folders: Cleanup::TemporaryFolders.new,
          program: Program.running
        )
          @spawn = FreshSpawn.new("fork-parent", directory, root, host, program:)
          @folders = folders
        end

        def call(recipe, max_test_runner_reuse = 1)
          LaunchSite.new(@folders).launch { |site| spawn(recipe, site, max_test_runner_reuse) }
        end

        private def spawn(recipe, site, reuse)
          # The results go on a pipe of their own, never on standard output.
          site.started_by(@spawn, Command.environment, [*recipe.words, reuse.to_s])
        end
      end
    end
  end
end
