# frozen_string_literal: true

require "json"

module PokaYokeMutation
  module Orchestrator
    module MutationServer
      class Outbox
        def initialize(output)
          @output = output
        end

        def deliver(message)
          json = JSON.generate(message)
          @output.write("Content-Length: #{json.bytesize}\r\n\r\n#{json}")
          @output.flush
        end
      end
    end
  end
end
