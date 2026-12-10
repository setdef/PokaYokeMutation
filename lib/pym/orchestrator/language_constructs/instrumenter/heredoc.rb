# frozen_string_literal: true

require_relative "../source_code/strings"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      class Instrumenter
        module Heredoc
          def self.kept?(node, red_rabbit)
            SourceCode::Strings.heredocs_at(node).any? { |heredoc| !red_rabbit.covers?(heredoc.location) }
          end
        end
      end
    end
  end
end
