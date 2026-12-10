# frozen_string_literal: true

require "prism"
require_relative "strings"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module SourceCode
        module Heredocs
          def self.in(node)
            Strings.heredocs_at(node) + node.compact_child_nodes.flat_map { |child| self.in(child) }
          end
        end
      end
    end
  end
end
