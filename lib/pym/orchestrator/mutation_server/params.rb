# frozen_string_literal: true

require_relative "fault"

module PokaYokeMutation
  module Orchestrator
    module MutationServer
      class Params
        def initialize(params)
          @params = params
        end

        def text(name)
          case (value = @params[name])
          when String, NilClass then value
          else raise(Fault.invalid_params(%(The "#{name}" of the request is a string.)))
          end
        end
      end
    end
  end
end
