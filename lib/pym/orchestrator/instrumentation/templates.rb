# frozen_string_literal: true

require_relative "template_file"

module PokaYokeMutation
  module Orchestrator
    class Instrumentation
      class Templates
        def initialize(parser)
          @parser = parser
        end

        def file(root, path)
          TemplateFile.new(root, path, @parser)
        end
      end
    end
  end
end
