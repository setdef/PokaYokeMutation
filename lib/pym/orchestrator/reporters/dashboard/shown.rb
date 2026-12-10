# frozen_string_literal: true

require_relative "../../../shared_kernel/generic/escaping"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module Dashboard
        module Shown
          LIMIT = 300
          private_constant(:LIMIT)

          def self.text(text)
            SharedKernel::Generic::Escaping.line(text.to_s.byteslice(0, LIMIT))
          end
        end
      end
    end
  end
end
