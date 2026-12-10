# frozen_string_literal: true

require_relative "../../../shared_kernel/generic/unsupported_error"
require_relative "../../../shared_kernel/verification/poka_yoke"
require_relative "rails_subprocess"
require_relative "runnable_method"

module PokaYokeMutation
  module ProjectProcess
    module TestRunners
      class MinitestRunner
        class TestClass
          ANONYMOUS = "The test class %<class>p, with the poka-yokes %<tests>s, has no name, " \
            "so pym can't give its poka-yokes IDs that stand for them in another process."
          private_constant(:ANONYMOUS)

          def initialize(klass, root)
            @klass = klass
            @root = root
          end

          def runnable_methods
            names = @klass.runnable_methods.sort
            return [] if names.empty?

            prefix = name(names)
            names.map { |method| runnable("#{prefix}##{method}", method) }
          end

          private def name(methods)
            klass = @klass
            prefix = klass.name or
              raise(SharedKernel::Generic::UnsupportedError, format(ANONYMOUS, class: klass, tests: methods.join(", ")))
            RailsSubprocess.refuse(klass, prefix)
            prefix
          end

          private def runnable(id, name)
            file = @klass.instance_method(name).source_location&.first
            RunnableMethod.new(
              @klass,
              name,
              SharedKernel::Verification::PokaYoke.new(id:, name:, file: file && @root.relative(file), location: nil)
            )
          end
        end
      end
    end
  end
end
