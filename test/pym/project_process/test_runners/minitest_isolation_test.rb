# frozen_string_literal: true

require_relative("../../../support/minitest_project")

module PokaYokeMutation
  # How the Minitest adapter treats a test class that includes Rails' isolation,
  # with small projects loaded into this process. Each project holds stand-ins
  # for the two modules that Rails includes in ActiveSupport::Testing::Isolation,
  # one of which it chooses when it loads.
  #
  # This class runs serially because its tests load test projects into this process, where their classes and the test
  # framework's settings stay for every thread.
  class MinitestIsolationTest < Minitest::Test
    include MinitestProject

    MODULES = <<~RUBY
      module ActiveSupport
        module Testing
          module Isolation
            module Forking; end
            module Subprocess; end
          end
        end
      end
    RUBY
    SUBPROCESSED = { "test/subprocessed_test.rb": <<~RUBY }.freeze
      #{MODULES}
      class SubprocessedTest < Minitest::Test
        include ActiveSupport::Testing::Isolation::Subprocess

        def test_alone = pass
      end
    RUBY
    FORKED = { "test/forked_test.rb": <<~RUBY }.freeze
      #{MODULES}
      class ForkedTest < Minitest::Test
        include ActiveSupport::Testing::Isolation::Forking

        def test_in_a_child = pass
      end
    RUBY
    MESSAGE = "The test class SubprocessedTest includes ActiveSupport::Testing::Isolation, " \
      "so Rails runs its poka-yokes in a new Ruby process when Ruby has no fork or NO_FORK is set. " \
      "That process would load your unchanged code, so pym can't run a red rabbit through them. " \
      "Run pym where Ruby has fork, as on Linux and macOS, with NO_FORK unset, " \
      "or leave the class's file out of minitest.test-files."
    private_constant(:FORKED, :MESSAGE, :MODULES, :SUBPROCESSED)

    def test_a_test_class_that_rails_runs_in_a_subprocess_raises_saying_it_cant_run_without_fork
      error = assert_raises(SharedKernel::Generic::UnsupportedError) { loaded(SUBPROCESSED) }

      assert_equal(MESSAGE, error.message)
    end

    def test_a_test_class_that_rails_runs_in_a_forked_child_loads
      refute_nil(listed(loaded(FORKED), "ForkedTest#test_in_a_child"))
    end
  end
end
