# frozen_string_literal: true

require "prism"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        module PlainString
          def self.of?(node)
            # A heredoc of several lines, and adjacent literals, are one
            # interpolated string whose parts are all strings.
            node.is_a?(Prism::StringNode) || (node.is_a?(Prism::InterpolatedStringNode) && node.parts.all?(Prism::StringNode))
          end
        end
      end
    end
  end
end
