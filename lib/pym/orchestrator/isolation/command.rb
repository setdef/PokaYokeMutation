# frozen_string_literal: true

require_relative("../../shared_kernel/protocol/active_red_rabbit_variable")
require_relative("../../shared_kernel/protocol/child_environment")
require_relative("../../shared_kernel/protocol/worker_variable")

module PokaYokeMutation
  module Orchestrator
    module Isolation
      module Command
        ENTRY = File.expand_path("../../project_process.rb", File.dirname(__FILE__))
        MAIN = "module PokaYokeMutation; ProjectProcess.main; end"
        public_constant(:ENTRY, :MAIN)

        def self.for(ruby, *arguments)
          # An array of arguments, so no shell parses a path. Ruby's own options
          # end at "--", and the rest reach ARGV, which the entry point empties.
          [ruby, "-r", ENTRY, "-e", MAIN, "--", *arguments]
        end

        def self.environment(id = nil, slot: nil)
          # With no ID, the variable is unset, whatever the orchestrator's own
          # environment holds, so no red rabbit is active.
          SharedKernel::Protocol::ChildEnvironment.with(
            SharedKernel::Protocol::ActiveRedRabbitVariable::NAME => id&.to_s,
            SharedKernel::Protocol::WorkerVariable::NAME => slot&.to_s
          )
        end
      end
    end
  end
end
