# frozen_string_literal: true

require_relative("../../../../../support/parse_worker_processes")

class ParsingWorkerTimeLimitTest < Minitest::Test
  parallelize_me!

  include ParseWorkerProcesses

  def silent(program)
    asked(start("$stdin.gets; $stdin.gets; #{program}"), plain, 0.2)
  end

  def test_a_worker_that_does_not_answer_in_time_stops_and_raises
    error = failure(silent("sleep")) { |worker| worker.verdicts([plain]) }

    expected = "A parse worker didn't answer within 0.2 seconds while it parsed red rabbit 1, from lib/x.rb."

    assert_equal(expected, error.message)
  end

  def test_a_worker_that_does_not_answer_in_time_for_several_plain_red_rabbits_names_their_red_rabbits
    group = plains(2)
    worker = start("$stdin.gets; $stdin.gets; sleep")
    worker.give("x = 1\n", 0.2)
    worker.ask(group)
    expected = "A parse worker didn't answer within 0.2 seconds while it parsed red rabbits 1 to 2, from lib/x.rb."

    error = failure(worker) { |slow| slow.verdicts(group) }

    assert_equal(expected, error.message)
  end

  def test_a_worker_that_does_not_answer_in_time_is_not_running_after
    worker = silent("sleep")
    failure(worker) { |slow| slow.verdicts([plain]) }

    refute_predicate(worker, :running?)
  end

  def test_a_worker_that_stops_in_the_middle_of_a_line_does_not_answer_in_time
    error = failure(silent("$stdout.write('{\"val'); sleep")) { |worker| worker.verdicts([plain]) }

    assert_includes(error.message, "didn't answer within")
  end

  def test_the_error_gives_the_last_lines_the_worker_wrote_to_standard_error
    worker = asked(start("$stdin.gets; $stdin.gets; warn('slow'); puts('1'); sleep"), plain)
    worker.verdicts([plain])
    worker.give("x = 1\n", 0.2)

    error = failure(worker) { |silent| silent.verdicts([plain]) }

    assert_includes(error.message, "from lib/x.rb.\nThe last lines it wrote to standard error:\nslow")
  end

  def test_a_worker_that_answers_in_time_gives_its_verdict
    worker = asked(start, plain, 20.0)

    assert_equal([true], worker.verdicts([plain]))
  end
end
