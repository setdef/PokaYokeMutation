# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module Dashboard
        class GitReference
          def initialize(text)
            _refs, @kind, *@name = text.split("/")
          end

          def version
            (@kind == "pull") ? "PR-#{@name.first}" : @name.join("/")
          end
        end
      end
    end
  end
end
