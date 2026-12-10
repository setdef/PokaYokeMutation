# frozen_string_literal: true

require "uri"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module Dashboard
        class PathPart
          def initialize(text)
            @text = text
          end

          def to_s
            @text.gsub(%r{[^/]+}) { |segment| URI.encode_uri_component(segment) }
          end
        end
      end
    end
  end
end
