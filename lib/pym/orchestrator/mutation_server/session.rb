# frozen_string_literal: true

require_relative "frames"
require_relative "outbox"

module PokaYokeMutation
  module Orchestrator
    module MutationServer
      class Session
        def initialize(frames, outbox, methods)
          @frames = frames
          @outbox = outbox
          @methods = methods
        end

        def call
          while (message = @frames.next)
            reply = message.answer(@methods)
            @outbox.deliver(reply) if reply
          end
        end
      end
    end
  end
end
