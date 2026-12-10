# frozen_string_literal: true

require_relative("../../../../../support/parse_worker_processes")

module PokaYokeMutation
  class ParsingWorkerProcessTest < Minitest::Test
    parallelize_me!

    include ParseWorkerProcesses

    def test_a_worker_says_that_a_plain_red_rabbit_that_parses_does
      worker = asked(start, plain)

      assert_equal([true], worker.verdicts([plain]))
    end

    def test_a_worker_says_that_a_plain_red_rabbit_that_does_not_parse_does_not
      invalid = plains(2).last

      assert_equal([false], asked(start, invalid).verdicts([invalid]))
    end

    def test_asking_a_worker_that_has_ended_raises_with_the_plain_red_rabbit
      worker = start("exit 1")
      wait_for_end(worker)
      expected = "A parse worker ended while it parsed red rabbit 1, from lib/x.rb."

      error = failure(worker) { |ended| asked(ended, plain) }

      assert_equal(expected, error.message)
    end

    def test_giving_a_source_to_a_worker_that_has_ended_raises_nothing
      worker = start("exit 0")
      wait_for_end(worker)

      worker.give("x = 1\n", 20.0)

      refute_predicate(worker, :running?)
    end

    def test_a_worker_that_ends_without_a_verdict_raises
      worker = asked(start("$stdin.gets; $stdin.gets"), plain)

      error = failure(worker) { |ended| ended.verdicts([plain]) }

      assert_includes(error.message, "ended while it parsed")
    end

    def test_a_worker_that_ends_while_it_parses_several_plain_red_rabbits_names_their_red_rabbits
      group = plains(3)
      worker = start("$stdin.gets; $stdin.gets")
      worker.give("x = 1\n", 20.0)
      worker.ask(group)
      expected = "A parse worker ended while it parsed red rabbits 1 to 3, from lib/x.rb."

      error = failure(worker) { |ended| ended.verdicts(group) }

      assert_equal(expected, error.message)
    end

    def test_a_worker_that_ends_partway_through_its_line_of_verdicts_ended_while_it_parsed_them
      group = plains(3)
      worker = start("$stdin.gets; $stdin.gets; print('01')")
      worker.give("x = 1\n", 20.0)
      worker.ask(group)
      expected = "A parse worker ended while it parsed red rabbits 1 to 3, from lib/x.rb."

      error = failure(worker) { |ended| ended.verdicts(group) }

      assert_equal(expected, error.message)
    end

    def test_a_worker_that_gives_fewer_verdicts_than_it_was_asked_for_raises_with_what_it_wrote
      group = plains(2)
      worker = start("$stdin.gets; $stdin.gets; puts('1'); sleep")
      worker.give("x = 1\n", 20.0)
      worker.ask(group)

      expected = "answered the request to parse red rabbits 1 to 2, from lib/x.rb, with \"1\""

      error = failure(worker) { |writing| writing.verdicts(group) }

      assert_includes(error.message, expected)
    end

    def test_a_worker_that_writes_something_else_raises_with_what_it_wrote
      worker = asked(start("$stdin.gets; $stdin.gets; puts('oops'); sleep"), plain)
      expected = "A parse worker answered the request to parse red rabbit 1, from lib/x.rb, " \
        "with \"oops\", not a result."

      error = failure(worker) { |writing| writing.verdicts([plain]) }

      assert_equal(expected, error.message)
    end

    def test_a_worker_that_raises_stops_what_it_started
      worker = asked(start("$stdin.gets; $stdin.gets; puts('oops'); sleep"), plain)
      failure(worker) { |writing| writing.verdicts([plain]) }

      refute_predicate(worker, :running?)
    end

    def test_stop_ends_a_worker_that_is_running
      worker = start("sleep")
      worker.stop

      refute_predicate(worker, :running?)
    end

    def test_stop_leaves_a_worker_that_ended_as_it_is
      worker = start("exit 0")
      wait_for_end(worker)
      worker.stop

      refute_predicate(worker, :running?)
    end

    def test_stop_may_come_twice
      worker = start("sleep")
      worker.stop
      worker.stop

      refute_predicate(worker, :running?)
    end

    def test_stop_closes_both_pipes
      input, output, waiter = popen_program("sleep")
      errors = Orchestrator::LanguageConstructs::Instrumenter::Parsing::WorkerStderr.open
      Orchestrator::LanguageConstructs::Instrumenter::Parsing::WorkerProcess.new(input, output, waiter, errors).stop

      assert_equal([true, true], [input.closed?, output.closed?])
    end

    def test_stop_may_find_what_the_worker_never_read_when_it_closes_the_pipe
      # On Windows, closing the pipe to a worker that has ended raises Errno::EPIPE for a line the worker never read.
      input, output, waiter = popen_program("exit 0")
      unreadable = Object.new
      unreadable.define_singleton_method(:close) { raise(Errno::EPIPE) }
      parsing = Orchestrator::LanguageConstructs::Instrumenter::Parsing
      worker = parsing::WorkerProcess.new(unreadable, output, waiter, parsing::WorkerStderr.open)
      worker.stop
      input.close

      refute_predicate(worker, :running?)
    end
  end
end
