# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      module ErrorSimulator
        module Visibility
          NAMES = %i[
            private
            protected
            public
            module_function
            private_constant
            public_constant
            private_class_method
            public_class_method
          ].freeze
          public_constant(:NAMES)
        end
      end
    end
  end
end
