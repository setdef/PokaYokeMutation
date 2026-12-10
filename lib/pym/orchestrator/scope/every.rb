# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module Scope
      class Every
        def files(names)
          names
        end

        def limit(result)
          result
        end
      end
    end
  end
end
