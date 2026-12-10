# frozen_string_literal: true

require_relative "fault"
require_relative "request"

module PokaYokeMutation
  module Orchestrator
    module MutationServer
      class Envelope
        NOT_A_REQUEST = "The message isn't a JSON-RPC request: %<why>s."
        private_constant(:NOT_A_REQUEST)

        def self.request(json)
          return new(json).request if json.is_a?(Hash)

          raise(Fault.invalid_request(format(NOT_A_REQUEST, why: "it isn't an object"), nil))
        end

        def initialize(message)
          @message = message
        end

        def request
          # A notification and a response get no answer, as JSON-RPC 2.0 says,
          # and the protocol defines neither from the client.
          return unless @message.key?(:method) && @message.key?(:id)

          Request.new(id:, name:, params:)
        end

        private def id
          case (id = @message[:id])
          when String, Integer, NilClass then id
          else invalid('its "id" is neither a string nor a whole number', nil)
          end
        end

        private def name
          invalid('its "jsonrpc" isn\'t "2.0"', id) unless @message[:jsonrpc] == "2.0"
          name = @message[:method]
          name.is_a?(String) ? name : invalid('its "method" isn\'t a string', id)
        end

        private def params
          params = @message.fetch(:params, Hash(nil))
          return params if params.is_a?(Hash)

          raise(Fault.invalid_params('The "params" of a request to this server are an object.', id))
        end

        private def invalid(why, id)
          raise(Fault.invalid_request(format(NOT_A_REQUEST, why:), id))
        end
      end
    end
  end
end
