# frozen_string_literal: true

require_relative("terminal/signals")
require_relative("usage/command_flags")

module PokaYokeMutation
  module Orchestrator
    class CLI
      class Settings < Data.define(:stdin, :stdout, :stderr, :env, :root, :pipeline, :signals, :flags)
        def self.defaults
          {
            stdin: $stdin,
            stdout: $stdout,
            stderr: $stderr,
            env: ENV,
            root: Dir.pwd,
            pipeline: nil,
            signals: Terminal::Signals.system,
            flags: Usage::CommandFlags,
          }
        end

        def initialize(**options)
          super(**Settings.defaults.merge(options))
        end

        # @dynamic stdin, stdout, stderr, env, root, pipeline, signals, flags
      end
    end
  end
end
