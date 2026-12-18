# frozen_string_literal: true

require "rbconfig"
require_relative "../../shared_kernel/verification/project/search_path"

module PokaYokeMutation
  module Orchestrator
    module Isolation
      class Program < Data.define(:ruby, :search_path)
        def self.running
          new(ruby: RbConfig.ruby, search_path: nil)
        end

        def self.of(project)
          new(ruby: project.ruby.path, search_path: project.search_path)
        end

        def environment
          SharedKernel::Verification::Project::SearchPath.environment(search_path)
        end

        # @dynamic ruby, search_path
      end
    end
  end
end
