# frozen_string_literal: true

require "etc"
require_relative "../shared_kernel/generic/project_paths/listed_folder"
require_relative("configure/config")
require_relative("configure/error")
require_relative("configure/problems")
require_relative("configure/resolution")
require_relative("configure/settings")

module PokaYokeMutation
  module Orchestrator
    class Configure
      def self.call(options: {}, file: nil, root: SharedKernel::Generic::ProjectPaths::ListedFolder.of)
        new.call(options:, file:, root:)
      end

      def initialize(processors: Etc.nprocessors)
        @processors = processors
      end

      def call(options: {}, file: nil, root: SharedKernel::Generic::ProjectPaths::ListedFolder.of)
        settings = Settings.from_project(root, file) + Settings.from_flags(options)
        problems = Problems.new(settings, root).to_a
        raise(Error, problems.join("\n")) unless problems.empty?

        Resolution.new(Settings.merge(settings), root, @processors).config
      end
    end
  end
end
