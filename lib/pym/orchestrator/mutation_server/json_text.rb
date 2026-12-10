# frozen_string_literal: true

require "json"
require_relative "../failures/raised"
require_relative "fault"

module PokaYokeMutation
  module Orchestrator
    module MutationServer
      module JsonText
        extend Failures::Raised

        def self.parse(body)
          text = body.dup.force_encoding(Encoding::UTF_8)
          # JSON.parse accepts a string that holds bytes that aren't UTF-8, so the check comes
          # first.
          raise(Fault.parse("The message isn't UTF-8 text.")) unless text.valid_encoding?

          JSON.parse(text, symbolize_names: true)
        rescue JSON::ParserError
          raise(Fault.parse("The message isn't JSON: #{rescued.message[/.*/]}"))
        end
      end
    end
  end
end
