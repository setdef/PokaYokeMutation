# frozen_string_literal: true

require_relative "../../../shared_kernel/generic/unsupported_error"
require_relative "../index"
require_relative "namesakes"
require_relative "same_id"
require_relative "test_class"

module PokaYokeMutation
  module ProjectProcess
    module TestRunners
      class MinitestRunner
        class Catalog
          def self.loaded?
            Object.const_defined?(:Minitest)
          end

          def self.take(root)
            # minitest/autorun's at_exit block runs every class in this list.
            # Emptying it keeps a project process that exits normally from
            # running the project's tests again, outside any test's bucket.
            registry = ::Minitest::Runnable.runnables
            classes = registry.dup
            registry.clear
            # Minitest::Test.runnable_methods seeds Ruby's random numbers with
            # Minitest.seed, and raises TypeError while it is nil. Minitest.run
            # sets it, which the adapter never calls. A fixed seed gives every
            # process the same random numbers.
            ::Minitest.seed ||= 0
            new(classes, root)
          end

          def initialize(classes, root)
            @methods = Index.new
            methods = classes.flat_map { |klass| TestClass.new(klass, root).runnable_methods }
            Namesakes.new(methods).told_apart.each { |method| add(method) }
          end

          def poka_yokes
            @methods.poka_yokes
          end

          def runnable_methods(ids)
            @methods.chosen(ids)
          end

          private def add(method)
            poka_yoke = method.poka_yoke
            earlier = @methods.runnable(poka_yoke.id)
            raise(SharedKernel::Generic::UnsupportedError, SameId.new(earlier.poka_yoke, poka_yoke).message) if earlier

            @methods.add(method)
          end
        end
      end
    end
  end
end
