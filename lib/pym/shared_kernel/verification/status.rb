# frozen_string_literal: true

module PokaYokeMutation
  module SharedKernel
    module Verification
      module Status
        def self.check(status, allowed, kind)
          return if allowed.include?(status)

          raise(ArgumentError, "unknown #{kind} status #{status.inspect}, expected one of #{allowed.join(', ')}")
        end
      end
    end
  end
end
