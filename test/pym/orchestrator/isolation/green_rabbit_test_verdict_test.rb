# frozen_string_literal: true

require_relative("../../../support/isolation_stand_ins")
require "pym/orchestrator/isolation/green_rabbit_test_verdict"
require "pym/orchestrator/isolation/messages"
require "pym/shared_kernel/generic/processes/ending"
require "pym/shared_kernel/generic/unsupported_error"
require "pym/shared_kernel/protocol/run_messages/green_rabbit_test"
require "pym/shared_kernel/protocol/run_messages/poka_yokes_load_error"
require "pym/shared_kernel/verification/green_rabbit_test_result"

module PokaYokeMutation
  # How the green rabbit test's messages and its process's ending become what
  # the green rabbit test found, or the error that stops the verification.
  class GreenRabbitTestVerdictTest < Minitest::Test
    GreenRabbitTest = SharedKernel::Protocol::RunMessages::GreenRabbitTest
    private_constant(:GreenRabbitTest)

    parallelize_me!

    include IsolationStandIns

    def ending(exit_status: 0, timed_out: false, errors: "")
      SharedKernel::Generic::Processes::Ending.new(exit_status:, signal: nil, timed_out:, duration_ms: 12.5, errors:)
    end

    def found(results = [sample_result("passed")])
      members = { buckets: { sample_poka_yoke.id => [3] }, static_bucket: [1], files_loaded_in_poka_yokes: [] }
      SharedKernel::Verification::GreenRabbitTestResult.new(results:, **members, duration_ms: 0.5)
    end

    def relayed(*objects)
      objects.map { |object| JSON.parse(JSON.generate(object)) }
    end

    def messages(*objects)
      Orchestrator::Isolation::Messages.new(relayed(*objects))
    end

    def passing(result = found)
      finished = result.results.map { |test_result| { finished: test_result.as_json } }
      [{ started: sample_poka_yoke.as_json }, *finished, { result: result.as_json }, { ended: true }]
    end

    def judged(said, ended = ending, minutes: 5, lost_status: nil)
      Orchestrator::Isolation::GreenRabbitTestVerdict
        .new(green_rabbit_test: GreenRabbitTest.within(minutes), messages: said, ending: ended, lost_status:).result
    end

    def refused(said, ended = ending, minutes: 5, lost_status: nil)
      error = assert_raises(Orchestrator::Isolation::GreenRabbitTestError) { judged(said, ended, minutes:, lost_status:) }
      error.message
    end

    def test_a_green_rabbit_test_whose_poka_yokes_passed_and_whose_process_ended_cleanly_gives_what_it_found
      assert_equal(found, judged(messages(*passing)))
    end

    def test_a_failed_poka_yoke_fails_the_green_rabbit_test_with_the_poka_yoke_and_its_failure
      failed = found([sample_result("failed", failure_message: "Expected 90")])

      refusal = refused(messages(*passing(failed)))

      assert_match(/\AFalse alarm in the green rabbit test: .*SampleTest#test_value .*\nExpected 90\z/m, refusal)
    end

    def test_a_green_rabbit_test_past_its_limit_names_the_option_that_sets_it
      started = messages({ started: sample_poka_yoke.as_json })
      message = refused(started, ending(exit_status: nil, timed_out: true), minutes: 0.5)

      assert_includes(message, "Your poka-yokes took more than 0.5 minutes in the green rabbit test")
      assert_includes(message, "--green-rabbit-test-timeout-minutes")
    end

    def test_a_green_rabbit_test_that_started_no_poka_yoke_in_time_says_so
      said = refused(messages, ending(exit_status: nil, timed_out: true))

      assert_includes(said, "didn't start a poka-yoke within 300 seconds")
    end

    def test_a_green_rabbit_test_that_raised_gives_the_error_and_the_end_of_standard_error
      error = "PokaYokeMutation::ProjectProcess::Runtime::Loader::Error: These instrumented files loaded"
      said = messages({ error: })

      assert_equal("#{error}\n[BUG] crash", refused(said, ending(exit_status: 1, errors: "[BUG] crash\n")))
    end

    def test_a_green_rabbit_test_whose_poka_yokes_failed_to_load_raises_what_the_fork_parent_raises_for_it
      said = messages({ load_error: "NameError: uninitialized constant Shop" }, { error: "NameError: Shop" })
      error = assert_raises(SharedKernel::Protocol::RunMessages::PokaYokesLoadError) { judged(said, ending(exit_status: 1, errors: "trace\n")) }

      assert_equal(
        "The project's poka-yokes failed to load, so pym can't run red rabbits through them. Loading them raised:\n" \
          "NameError: uninitialized constant Shop\nThe end of the process's standard error:\ntrace",
        error.message
      )
    end

    def test_a_green_rabbit_test_whose_bundle_cant_be_set_up_raises_what_bundler_raised_and_what_to_do
      said = messages({ bundle_error: "Bundler::GemNotFound: Could not find gem 'shop'" }, { error: "NameError: Shop" })
      error = assert_raises(SharedKernel::Protocol::RunMessages::PokaYokesLoadError) { judged(said, ending(exit_status: 1, errors: "trace\n")) }

      assert_equal(
        "pym can't set up the project's bundle, so it can't load the poka-yokes or run red rabbits through them. " \
          "Setting it up raised:\nBundler::GemNotFound: Could not find gem 'shop'\nThe end of the process's " \
          "standard error:\ntrace\nRun `bundle install` to install the gems that the Gemfile lists, or correct " \
          "the Gemfile if Bundler can't read it, then run `pym verify` again.",
        error.message
      )
    end

    def test_a_green_rabbit_test_whose_poka_yokes_cant_run_here_raises_why_alone_as_an_unsupported_error
      said = messages({ unsupported: "The test class ShopTest can't run here." }, { error: "UnsupportedError: no" })
      error = assert_raises(SharedKernel::Generic::UnsupportedError) { judged(said, ending(exit_status: 1, errors: "trace\n")) }

      assert_equal("The test class ShopTest can't run here.", error.message)
    end

    def test_a_green_rabbit_test_that_crashed_says_how_its_process_ended_and_during_which_poka_yoke
      said = messages({ started: sample_poka_yoke.as_json })

      assert_equal(
        "The green rabbit test's process exited with status 3, while SampleTest#test_value ran.",
        refused(said, ending(exit_status: 3))
      )
    end

    def test_a_green_rabbit_test_that_found_something_and_then_crashed_still_fails
      refusal = refused(messages(*passing.first(3)), ending(exit_status: 1))

      assert_equal("The green rabbit test's process exited with status 1.", refusal)
    end

    def test_a_green_rabbit_test_whose_status_ruby_lost_is_said_in_the_words_that_it_was_given_for_it
      assert_equal("Lost.", refused(messages(*passing), ending(exit_status: nil), lost_status: "Lost."))
    end

    def test_the_green_rabbit_test_gives_what_it_found_once_it_lands
      landed = Orchestrator::Isolation::GreenRabbitTestVerdict.awaited(GreenRabbitTest.within(5)) do |landing|
        landing.call(messages(*passing), ending)
      end

      assert_equal(found, landed)
    end

    def test_a_green_rabbit_test_that_never_lands_is_an_error
      assert_raises(SharedKernel::Protocol::RunMessages::Error) { Orchestrator::Isolation::GreenRabbitTestVerdict.awaited(GreenRabbitTest.within(5)) { nil } }
    end
  end
end
