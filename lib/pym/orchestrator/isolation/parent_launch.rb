# frozen_string_literal: true

require "rbconfig"
require_relative "../../shared_kernel/generic/processes/child_process"
require_relative "../../shared_kernel/protocol/child_environment"
require_relative "../cleanup/temporary_folders"
require_relative "command"
require_relative "launch_site"
require_relative "output_files"

module PokaYokeMutation
  module Orchestrator
    module Isolation
      class ParentLaunch
        def initialize(directory, root, process = Process, folders: Cleanup::TemporaryFolders.new, ruby: RbConfig.ruby)
          @start = Command.for(ruby, "fork-parent", directory)
          @root = root
          @process = process
          @folders = folders
        end

        def call(recipe)
          LaunchSite.new(@folders).launch { |site| spawn(recipe, site) }
        end

        private def spawn(recipe, site)
          # The results go on a pipe of their own, never on standard output.
          argv = [*@start, *recipe.words, site.descriptor, site.folder]
          keeper_environment = SharedKernel::Protocol::ChildEnvironment.with
          SharedKernel::Generic::Processes::ChildProcess.started(keeper_environment, @process) do |group|
            @process.spawn(Command.environment, *argv, options(site, group))
          end
        end

        private def options(site, group)
          site.redirects.merge(chdir: @root).merge(group.spawn_options)
        end
      end
    end
  end
end
