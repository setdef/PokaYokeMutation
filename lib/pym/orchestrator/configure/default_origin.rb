# frozen_string_literal: true

require_relative("origin")

module PokaYokeMutation
  module Orchestrator
    class Configure
      class DefaultOrigin < Origin
        AS_WRITTEN = -> (name) { name }
        private_constant(:AS_WRITTEN)

        def self.instance
          new(label: nil, spelling: AS_WRITTEN)
        end

        def mention(name)
          %("#{name}" by default)
        end
      end
    end
  end
end
