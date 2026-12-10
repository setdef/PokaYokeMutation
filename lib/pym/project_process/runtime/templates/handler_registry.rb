# frozen_string_literal: true

module PokaYokeMutation
  module ProjectProcess
    module Runtime
      module Templates
        module HandlerRegistry
          ERB = :erb
          private_constant(:ERB)

          def register_template_handler(*extensions, handler)
            super
            # Whatever handler the project registers for ERB, the last one
            # registered is wrapped, because ActionView compiles a template
            # through it.
            return unless extensions.any? { |extension| extension.to_sym == ERB }

            # The file requires delegate, which defines constants that a
            # project could define too, so it loads when ActionView, which
            # requires delegate itself, registers a handler for .erb.
            require_relative("erb_handler")
            super(ERB, ErbHandler.new(handler))
          end
        end
      end
    end
  end
end
