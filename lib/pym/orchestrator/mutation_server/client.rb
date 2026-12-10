# frozen_string_literal: true

require_relative "hangup"
require_relative "progress"
require_relative "session"

module PokaYokeMutation
  module Orchestrator
    module MutationServer
      class Client < Data.define(:frames, :outbox, :signals)
        def serve(methods)
          Session.new(frames, outbox, methods).call
        end

        def listeners
          [Progress.new(outbox), Hangup.new(frames, signals)]
        end

        # @dynamic frames, outbox, signals
      end
    end
  end
end
