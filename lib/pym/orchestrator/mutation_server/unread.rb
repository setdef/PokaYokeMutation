# frozen_string_literal: true

require_relative "framing"

module PokaYokeMutation
  module Orchestrator
    module MutationServer
      class Unread
        def initialize(head_limit, body_limit)
          @framing = Framing.new(head_limit, body_limit)
          @bytes = String.new(encoding: Encoding::BINARY)
          @drop = 0
        end

        def add(chunk)
          @bytes << chunk
        end

        def take
          drop
          return if @drop.positive?

          cut = @framing.cut(@bytes)
          cut && taken(cut)
        end

        private def drop
          dropped = [@drop, @bytes.bytesize].min
          @bytes.slice!(0, dropped)
          @drop -= dropped
        end

        private def taken(cut)
          @drop = cut.dropped
          drop
          cut.message
        end
      end
    end
  end
end
