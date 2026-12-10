# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module MutationServer
      class Fault < StandardError
        attr_reader :code, :id

        def self.parse(message)
          new(-32_700, message)
        end

        def self.invalid_request(message, id)
          new(-32_600, message, id)
        end

        def self.no_method(message)
          new(-32_601, message)
        end

        def self.invalid_params(message, id = nil)
          new(-32_602, message, id)
        end

        def self.internal(message)
          new(-32_603, message)
        end

        def self.unfinished(message)
          # JSON-RPC 2.0 leaves the codes from -32000 to -32099 to the server.
          new(-32_000, message)
        end

        def initialize(code, message, id = nil)
          super(message)
          @code = code
          @id = id
        end

        def for(id)
          Fault.new(code, message, id)
        end

        def answer(_methods)
          reply
        end

        def reply
          # JSON holds only UTF-8 text, and an error's message can hold any
          # bytes, such as those of a file's name.
          text = message.dup.force_encoding(Encoding::UTF_8).scrub
          { jsonrpc: "2.0", id:, error: { code:, message: text } }
        end

        # @dynamic code, id
      end
    end
  end
end
