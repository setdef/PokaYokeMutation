# frozen_string_literal: true

module PokaYokeMutation
  module ProjectProcess
    module TestRunners
      class MinitestRunner
        module InlineExecutor
          def self.around
            saved = ::Minitest.parallel_executor
            # Minitest's own executor runs a parallelize_me! class's tests only
            # in threads that Minitest.run starts, so they would run later or
            # never, outside their turn and their bucket.
            ::Minitest.parallel_executor = self
            begin
              yield
            ensure
              ::Minitest.parallel_executor = saved
            end
          end

          def self.<<(job)
            klass, name, reporter = job
            ::Minitest::Runnable.run(klass, name, reporter)
          end
        end
      end
    end
  end
end
