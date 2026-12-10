# frozen_string_literal: true

require_relative "requested"

module PokaYokeMutation
  module Orchestrator
    module MutationServer
      class MutationTest
        def initialize(configuration, runs, client)
          @configuration = configuration
          @runs = runs
          @client = client
        end

        def call(params)
          target = Requested.new(params, @configuration.root).target
          @runs.verify(@configuration.read, target, @client.listeners)
          # Every result went in a notification as it came, and the VS Code
          # plugin handles the answer's results as it handles a notification's,
          # so results here would come twice, as StrykerJS's empty answer avoids.
          { files: {} }
        end
      end
    end
  end
end
