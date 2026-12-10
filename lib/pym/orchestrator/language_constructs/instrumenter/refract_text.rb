# frozen_string_literal: true

require "refract"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      class Instrumenter
        class RefractText
          def initialize(node)
            @node = node
          end

          def to_s
            Refract::Formatter.new.format_node(Refract::Converter.new.visit(@node)).source
          end
        end
      end
    end
  end
end
