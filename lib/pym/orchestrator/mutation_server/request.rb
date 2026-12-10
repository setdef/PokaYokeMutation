# frozen_string_literal: true

require_relative "../failures/raised"
require_relative "failure"
require_relative "fault"

module PokaYokeMutation
  module Orchestrator
    module MutationServer
      class Request < Data.define(:id, :name, :params)
        def answer(methods)
          # @type var result: Hash[Symbol, untyped]?
          result = nil
          error = Failures::Raised.by { result = method_in(methods).call(params) }
          error ? Failure.new(error).reply(id) : { jsonrpc: "2.0", id:, result: }
        end

        private def method_in(methods)
          methods.fetch(name) { raise(Fault.no_method(%(The server has no method "#{name}".))) }
        end

        # @dynamic id, name, params
      end
    end
  end
end
