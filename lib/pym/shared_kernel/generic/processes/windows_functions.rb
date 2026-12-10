# frozen_string_literal: true

require "fiddle"

module PokaYokeMutation
  module SharedKernel
    module Generic
      module Processes
        module WindowsFunctions
          LIBRARY = -> { Fiddle.dlopen("kernel32") }
          private_constant(:LIBRARY)

          def self.of(arguments, results)
            -> (name) { Fiddle::Function.new(LIBRARY.call[name.to_s], arguments.fetch(name, []), results[name]) }
          end
        end
      end
    end
  end
end
