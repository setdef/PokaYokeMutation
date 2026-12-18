# frozen_string_literal: true

require_relative "herb_tags"
require_relative "templates"

module PokaYokeMutation
  module Orchestrator
    class Instrumentation
      class HerbTemplates
        HERB = -> { require("herb").then { ::Herb } }
        public_constant(:HERB)

        def initialize(herb = HERB)
          @herb = herb
          @templates = nil
        end

        def file(root, path)
          (@templates ||= Templates.new(HerbTags.new(@herb.call))).file(root, path)
        end
      end
    end
  end
end
