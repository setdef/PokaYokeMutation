# frozen_string_literal: true

require_relative("../../../shared_kernel/generic/project_paths/file_name")
require_relative("../../configure/error")
require_relative("../terminal/color")
require_relative("andon_cord")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Verify
        class Run
          def initialize(pipeline:, streams:, env:, root:)
            @pipeline = pipeline
            @streams = streams
            @env = env
            @root = root
          end

          def call(options:, file:, no_color:)
            execute(options, file, no_color)
          end

          private def execute(options, file, no_color)
            # File.expand_path and File.file? raise ArgumentError on a NUL byte.
            if file&.include?("\0")
              raise(
                Configure::Error,
                %(The configuration file "#{SharedKernel::Generic::ProjectPaths::FileName.shown(file)}" has a NUL byte.)
              )
            end

            # Configure knows every language construct's name, so it loads Prism, which `pym
            # --version` and `pym help` never load.
            require_relative("../../configure")
            config = Configure.call(options:, file:, root: @root)
            miss_rate = @pipeline.call(config, @streams, Terminal::Color.from(@env, no_color))
            AndonCord.new(config.andon).pull(miss_rate, @streams.stderr)
          end
        end
      end
    end
  end
end
