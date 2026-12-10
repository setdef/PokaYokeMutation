# frozen_string_literal: true

require_relative "../shared_kernel/protocol/test_runner_recipe"
require_relative "test_runners"
require_relative "unbundled_runner"

module PokaYokeMutation
  module ProjectProcess
    class Words
      attr_reader :directory

      def self.take(argv)
        new(argv.shift(argv.size))
      end

      def initialize(words)
        @mode, @directory, *rest = words
        @recipe_words = rest.shift(2)
        @details = rest
      end

      def build(modes, root, failure = nil)
        mode = modes[@mode] or raise(ArgumentError, "No project process has the mode #{@mode.inspect}.")
        mode.call.build(runner(root, failure), @details)
      end

      private def runner(root, failure)
        # Without a bundle no test runner can load the project's poka-yokes, and
        # the mode says so where it loads them, as it says any other failure to
        # load them.
        return UnbundledRunner.new(failure) if failure

        SharedKernel::Protocol::TestRunnerRecipe.build_from_words(TestRunners::BY_NAME, root, @recipe_words)
      end

      # @dynamic directory
    end
  end
end
