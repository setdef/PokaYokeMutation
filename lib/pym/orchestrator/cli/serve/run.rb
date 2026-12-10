# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Serve
        class Run
          def initialize(streams:, settings:, pipeline:)
            @streams = streams
            @settings = settings
            @pipeline = pipeline
          end

          def call(channel, options:)
            # The methods parse with Prism, which `pym serve --help` never needs.
            require_relative("../../mutation_server/methods")
            # The environment is read before the channel opens, so that a mistake in it stops the
            # command before any client connects.
            answering = answers(options, @pipeline.served(@streams.stderr))
            channel.open { |input, output| serve(input, output, answering) }
            0
          end

          private def serve(input, output, answering)
            client = MutationServer::Client.new(
              frames: MutationServer::Frames.new(input),
              outbox: MutationServer::Outbox.new(output),
              signals: @settings.signals
            )
            client.serve(answering.call(client))
          end

          private def answers(options, runs)
            configuration = MutationServer::Configuration.new(@settings.root, options)
            lambda do |client|
              {
                configure: configuration,
                discover: MutationServer::Discover.new(configuration, runs),
                mutationTest: MutationServer::MutationTest.new(configuration, runs, client),
              }.transform_keys(&:to_s)
            end
          end
        end
      end
    end
  end
end
