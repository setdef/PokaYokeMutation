# frozen_string_literal: true

require "json"

module PokaYokeMutation
  module SharedKernel
    module Protocol
      module RunMessages
        module Retire
          KEY = "retire"
          LINE = "#{JSON.generate({ KEY => true })}\n".freeze
          public_constant(:KEY, :LINE)

          def self.line?(line)
            object = JSON.parse(line)
            object.is_a?(Hash) && object.key?(KEY)
          end
        end
      end
    end
  end
end
