# frozen_string_literal: true

module PokaYokeMutation
  module ProjectProcess
    module Runtime
      module Templates
        module MethodWatch
          METHODS = %i[initialize read_template_file register_template_handler].freeze
          public_constant(:METHODS)

          private def method_added(method)
            super
            # A method defined in another Ractor is defined in no library that
            # a hook is for.
            Templates.added(self, method) if METHODS.include?(method) && Ractor.current.equal?(Ractor.main)
          end
        end
      end
    end
  end
end
