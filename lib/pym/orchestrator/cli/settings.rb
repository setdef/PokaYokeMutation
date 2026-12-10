# frozen_string_literal: true

require_relative("../../shared_kernel/generic/project_paths/listed_folder")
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
            root: SharedKernel::Generic::ProjectPaths::ListedFolder.of,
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
