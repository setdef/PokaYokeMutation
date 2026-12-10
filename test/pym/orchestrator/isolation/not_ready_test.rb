# frozen_string_literal: true

require_relative("../../../test_helper")
require "json"
require "pym/orchestrator/isolation/not_ready"
require "pym/shared_kernel/generic/unsupported_error"
require "pym/shared_kernel/protocol/run_messages/error"
require "pym/shared_kernel/protocol/run_messages/poka_yokes_load_error"

module PokaYokeMutation
  class NotReadyTest < Minitest::Test
    parallelize_me!

    REASON = "The test class ShopTest can't run here."
    private_constant(:REASON)

    def not_ready(said, errors = "")
      Orchestrator::Isolation::NotReady.new(JSON.parse(JSON.generate(said)), errors).error
    end

    def test_a_parent_that_loaded_no_poka_yokes_in_time_gives_the_limit_and_the_advice_it_was_given
      error = Orchestrator::Isolation::NotReady.late(2.5, "Check the helper.")

      assert_instance_of(SharedKernel::Protocol::RunMessages::Error, error)
      assert_equal("The fork parent didn't load the poka-yokes within 2.5 seconds. Check the helper.", error.message)
    end

    def test_a_parent_that_said_it_was_ready_is_no_error
      assert_nil(not_ready({ ready: true }))
    end

    def test_a_parent_that_said_its_poka_yokes_raised_loading_gives_what_they_raised_and_the_end_of_its_standard_error
      error = not_ready({ load_error: "NameError: Shop" }, "trace\n")

      assert_instance_of(SharedKernel::Protocol::RunMessages::PokaYokesLoadError, error)
      assert_includes(error.message, "Loading them raised:\nNameError: Shop\n")
      assert_includes(error.message, "trace")
    end

    def test_a_parent_that_said_its_bundle_cant_be_set_up_gives_what_it_raised_and_what_to_do
      error = not_ready({ bundle_error: "Bundler::GemfileError: Gemfile syntax error" })

      assert_instance_of(SharedKernel::Protocol::RunMessages::PokaYokesLoadError, error)
      assert_includes(error.message, "Setting it up raised:\nBundler::GemfileError: Gemfile syntax error\n")
      assert_includes(error.message, "`bundle install`")
    end

    def test_a_parent_that_said_nothing_on_its_standard_error_gives_no_line_for_it
      error = not_ready({ bundle_error: "Bundler::GemfileError: Gemfile syntax error" })

      refute_includes(error.message, "standard error")
    end

    def test_a_parent_that_said_its_poka_yokes_cant_run_there_gives_the_reason_alone
      error = not_ready({ unsupported: REASON }, "trace\n")

      assert_instance_of(SharedKernel::Generic::UnsupportedError, error)
      assert_equal(REASON, error.message)
    end

    def test_a_parent_that_said_anything_else_or_nothing_gives_a_fault_of_this_gem
      errors = [{ error: "boom" }, nil].map { |said| not_ready(said) }

      assert_equal([SharedKernel::Protocol::RunMessages::Error] * 2, errors.map(&:class))
    end
  end
end
