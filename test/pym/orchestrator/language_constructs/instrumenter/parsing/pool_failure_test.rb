# frozen_string_literal: true

require_relative("../../../../../support/parse_workers")
require_relative("../../../../../support/running_syntax")
require "minitest/mock"

module PokaYokeMutation
  # This class runs serially because its tests replace `Limit.seconds`, which every thread shares.
  class ParsingPoolFailureTest < Minitest::Test
    include ParseWorkers

    Pool = Orchestrator::LanguageConstructs::Instrumenter::Parsing::Pool
    Limit = Orchestrator::LanguageConstructs::Instrumenter::Parsing::Limit
    SOURCE = "x = 1\n"
    private_constant(:Limit, :Pool, :SOURCE)

    def failure(behavior, folder)
      assert_raises(Orchestrator::LanguageConstructs::Instrumenter::Error) do
        Pool.new(2, RunningSyntax::SYNTAX, 1, worker_command(behavior, folder, 2)).open { |pool| pool.valid(SOURCE, plains(2)) }
      end
    end

    def test_it_raises_when_a_worker_dies_and_names_the_job
      with_workers do |folder|
        expected = "A parse worker ended while it parsed red rabbit 1, from lib/x.rb."

        assert_equal(expected, failure(:dies_after_taking_the_job, folder).message)
      end
    end

    def test_it_raises_when_a_worker_writes_something_that_is_not_json
      with_workers do |folder|
        expected = "A parse worker answered the request to parse red rabbit 1, from lib/x.rb, " \
          "with \"oops\", not a result."

        assert_equal(expected, failure(:answers_with_text, folder).message)
      end
    end

    def test_it_raises_when_a_worker_writes_json_that_is_not_a_verdict
      with_workers do |folder|
        message = failure(:answers_with_json_that_is_no_verdict, folder).message

        assert_includes(message, "answered the request to parse red rabbit 1, from lib/x.rb, with \"{\\\"id\\\":999}\"")
      end
    end

    # Both workers end at once. The pool names the job of the worker whose
    # write finds it gone, which is the second one when it ends before the
    # pool writes to it while the first still runs.
    def test_it_raises_when_a_worker_ends_before_it_takes_the_job
      with_workers do |folder|
        expected = %r{\AA parse worker ended while it parsed red rabbit [12], from lib/x\.rb\.\z}

        assert_match(expected, failure(:ends_at_once, folder).message)
      end
    end

    def test_it_raises_when_a_worker_does_not_answer_in_time_and_names_the_job
      with_workers do |folder|
        expected = "A parse worker didn't answer within 0.2 seconds while it parsed red rabbit 1, from lib/x.rb."

        message = Limit.stub(:seconds, 0.2) { failure(:never_answers, folder).message }

        assert_equal(expected, message)
      end
    end

    def test_it_gives_the_worker_a_limit_from_the_time_that_parsing_the_file_takes
      seen = []
      limit = -> (source, syntax) { (seen << [source, syntax]) && 0.2 }
      with_workers do |folder|
        Limit.stub(:seconds, limit) { failure(:never_answers, folder) }
      end

      assert_equal([[SOURCE, RunningSyntax::SYNTAX]], seen)
    end

    def test_it_puts_the_last_lines_of_the_standard_error_of_a_worker_in_the_message
      with_workers do |folder|
        message = failure(:dies_with_a_message, folder).message

        assert_equal("The last lines it wrote to standard error:\nboom", message.lines.drop(1).join)
      end
    end

    def test_it_raises_when_the_command_does_not_exist
      assert_raises(SystemCallError) do
        Pool.new(2, RunningSyntax::SYNTAX, 1, ["pym-no-such-command"]).open { |pool| pool.valid(SOURCE, plains(1)) }
      end
    end

    def test_it_ends_every_worker_when_it_raises_and_is_not_stopped_after
      with_workers do |folder|
        pool = Pool.new(2, RunningSyntax::SYNTAX, 1, worker_command(:answers_with_text, folder, 2))

        assert_raises(Orchestrator::LanguageConstructs::Instrumenter::Error) { pool.valid(SOURCE, plains(2)) }
      end
    end
  end
end
