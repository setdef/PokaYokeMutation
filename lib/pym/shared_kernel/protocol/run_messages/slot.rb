# frozen_string_literal: true

module PokaYokeMutation
  module SharedKernel
    module Protocol
      module RunMessages
        module Slot
          def self.lowest_free(taken)
            slot = 0
            slot += 1 while taken.include?(slot)
            slot
          end
        end
      end
    end
  end
end
