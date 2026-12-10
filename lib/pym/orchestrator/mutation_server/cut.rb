# frozen_string_literal: true

require_relative "body"

module PokaYokeMutation
  module Orchestrator
    module MutationServer
      class Cut < Data.define(:dropped, :message)
        def self.body(bytes, start, length)
          finish = start + length
          return if bytes.bytesize < finish

          new(dropped: finish, message: Body.new(text: bytes.byteslice(start, length).to_s))
        end

        # @dynamic dropped, message
      end
    end
  end
end
