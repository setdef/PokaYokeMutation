# frozen_string_literal: true

require_relative("../../../../../support/parse_worker_processes")

module PokaYokeMutation
  class ParsingWorkerStandardErrorTest < Minitest::Test
    parallelize_me!

    include ParseWorkerProcesses

    def job_message(fault)
      "A parse worker #{fault} red rabbit 1, from lib/x.rb"
    end

    def test_a_worker_that_ends_gives_the_last_lines_it_wrote_to_standard_error
      worker = asked(start("$stdin.gets; $stdin.gets; warn('first'); warn('boom'); exit 2"), plain)

      error = failure(worker) { |ended| ended.verdicts([plain]) }

      expected = "#{job_message('ended while it parsed')}.\nThe last lines it wrote to standard error:\nfirst\nboom"

      assert_equal(expected, error.message)
    end

    def test_a_worker_that_writes_something_else_gives_the_last_lines_it_wrote_to_standard_error
      worker = asked(start("$stdin.gets; $stdin.gets; warn('boom'); puts('oops'); sleep"), plain)

      error = failure(worker) { |writing| writing.verdicts([plain]) }

      assert_includes(error.message, "with \"oops\", not a result.\nThe last lines it wrote to standard error:\nboom")
    end

    def test_a_worker_that_has_ended_gives_the_last_lines_it_wrote_to_standard_error_when_asked
      worker = start("warn('boom'); exit 1")
      wait_for_end(worker)

      error = failure(worker) { |ended| asked(ended, plain) }

      assert_includes(error.message, "The last lines it wrote to standard error:\nboom")
    end

    def test_a_worker_that_writes_a_lot_to_standard_error_does_not_hang
      # A pipe that nothing reads holds 64 KiB or less, and the worker would wait for ever to write more.
      worker = asked(start("$stdin.gets; $stdin.gets; $stderr.write('x' * 200_000); puts('1')"), plain)

      assert_equal([true], worker.verdicts([plain]))
    end

    def test_stop_deletes_the_file_of_standard_error
      input, output, waiter = popen_program("sleep")
      errors = Orchestrator::LanguageConstructs::Instrumenter::Parsing::WorkerStderr.open
      path = errors.stream.path
      Orchestrator::LanguageConstructs::Instrumenter::Parsing::WorkerProcess.new(input, output, waiter, errors).stop

      refute_path_exists(path)
    end
  end
end
