# frozen_string_literal: true

require_relative "discovered_files"
require_relative "requested"

module PokaYokeMutation
  module Orchestrator
    module MutationServer
      class Discover
        def initialize(configuration, runs)
          @configuration = configuration
          @runs = runs
        end

        def call(params)
          target = Requested.new(params, @configuration.root).target
          { files: DiscoveredFiles.new(@runs.discover(@configuration.read, target)).to_h }
        end
      end
    end
  end
end
