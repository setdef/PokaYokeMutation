# frozen_string_literal: true

require_relative("init/command")
require_relative("init/prompt")
require_relative("init/run")
require_relative("serve/channels")
require_relative("serve/command")
require_relative("serve/run")
require_relative("verify/assembler")
require_relative("verify/command")
require_relative("verify/run")

module PokaYokeMutation
  module Orchestrator
    class CLI
      class Commands
        def initialize(settings, streams, information)
          @settings = settings
          @streams = streams
          @information = information
          @table = { init: init_command, verify: verify_command, serve: serve_command }.transform_keys(&:to_s)
        end

        def named(word)
          @table[word.to_s]
        end

        private def init_command
          prompt = Init::Prompt.new(@settings.stdin, @streams.stderr)
          init = Init::Run.new(streams: @streams, root: @settings.root, prompt:)
          Init::Command.new(init:, information: @information, flags: @settings.flags)
        end

        private def verify_command
          pipeline = settings_pipeline
          verification = Verify::Run.new(pipeline:, streams: @streams, env: @settings.env, root: @settings.root)
          Verify::Command.new(
            verification:,
            information: @information,
            signals: @settings.signals,
            flags: @settings.flags
          )
        end

        private def serve_command
          serve = Serve::Run.new(streams: @streams, settings: @settings, pipeline: settings_pipeline)
          channels = Serve::Channels.new(stdin: @settings.stdin, streams: @streams)
          Serve::Command.new(
            serve:, channels:, information: @information, signals: @settings.signals, flags: @settings.flags
          )
        end

        private def settings_pipeline
          @settings.pipeline || Verify::Assembler.new(@settings.root, env: @settings.env)
        end
      end
    end
  end
end
