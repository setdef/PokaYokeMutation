# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module Scope
      class Anywhere
        def contains?(_location)
          true
        end
      end
    end
  end
end
