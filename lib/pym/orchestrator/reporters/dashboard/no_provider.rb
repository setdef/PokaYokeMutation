# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module Dashboard
        class NoProvider
          def initialize(_env); end

          def project
            nil
          end

          def version
            nil
          end
        end
      end
    end
  end
end
