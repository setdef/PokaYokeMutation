# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module MutationServer
      class Hangup
        def initialize(frames, signals)
          @frames = frames
          @signals = signals
          @stopped = false
        end

        def call(_event)
          return if @stopped

          @frames.pump
          stop if @frames.ended?
        end

        private def stop
          # Only once: the stop ends the verification, and that end mustn't count as a second
          # signal, which would leave the verification's files behind.
          @stopped = true
          @signals.stop("TERM")
        end
      end
    end
  end
end
