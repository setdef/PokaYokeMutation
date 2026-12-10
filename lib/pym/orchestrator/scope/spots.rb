# frozen_string_literal: true

require_relative "../source_text/text"
require_relative "spot"

module PokaYokeMutation
  module Orchestrator
    module Scope
      class Spots
        def initialize(root, texts)
          @root = root
          @texts = texts
          @sources = {}
        end

        def of(red_rabbit)
          name = red_rabbit.file
          source = @sources[name] ||= [File.realpath(name, @root), SourceText::Text.new(@texts[name])]
          path, text = source
          Spot.new(path:, location: red_rabbit.location_in(text), red_rabbit:)
        end
      end
    end
  end
end
