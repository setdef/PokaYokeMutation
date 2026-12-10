# frozen_string_literal: true

require "rbconfig"
require_relative "../../../shared_kernel/protocol/child_environment"
require_relative "../../process_control/child_pipes"
require_relative "../../process_control/line_queue"
require_relative "group"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module LiveLog
        class Recipe < Data.define(:words, :seconds)
          SERVER = new(
            words: lambda do |page|
              program = File.expand_path("../../../live_log_server", File.dirname(__FILE__))
              run = "module PokaYokeMutation; LiveLogServer.run(ARGV.fetch(0)); end"
              [RbConfig.ruby, "--disable=gems,rubyopt", "-r", program, "-e", run, "--", page]
            end,
            seconds: 10.0
          )
          public_constant(:SERVER)

          def spawn(page)
            to_server, input, output, from_server = Array.new(2) { IO.pipe }
              .flatten
            pid = Process.spawn(
              SharedKernel::Protocol::ChildEnvironment.with,
              *words.call(page),
              { in: to_server, out: from_server, err: File::NULL, **GROUP }
            )
            [to_server, from_server].each(&:close)
            [pid, ProcessControl::ChildPipes.new(input, output), ProcessControl::LineQueue.new(input)]
          end

          # @dynamic words, seconds
        end
      end
    end
  end
end
