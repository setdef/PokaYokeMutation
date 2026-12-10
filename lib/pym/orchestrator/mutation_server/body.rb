# frozen_string_literal: true

require_relative "../failures/raised"
require_relative "envelope"
require_relative "fault"
require_relative "json_text"

module PokaYokeMutation
  module Orchestrator
    module MutationServer
      class Body < Data.define(:text)
        include Failures::Raised

        def answer(methods)
          Envelope.request(JsonText.parse(text))&.answer(methods)
        rescue Fault
          rescued.reply
        end

        # @dynamic text
      end
    end
  end
end
