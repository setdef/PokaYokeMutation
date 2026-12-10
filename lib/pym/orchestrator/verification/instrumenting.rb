# frozen_string_literal: true

require_relative "../instrumentation"
require_relative "../scope"
require_relative "../scope/files"
require_relative "../wording/quantity"

module PokaYokeMutation
  module Orchestrator
    class Verification
      class Instrumenting
        def initialize(project, config, log, target = Scope::EVERY)
          @project = project
          @config = config
          @log = log
          @target = target
        end

        def call
          paths = @target.files(Scope::Files.new(@project.root, @config.scope).to_a)
          @log.show_status("Making red rabbits from #{Wording::Quantity.new(paths.size, 'file')}...")
          @target.limit(Instrumentation.new(@project, @config, log: @log).call(paths))
        end
      end
    end
  end
end
