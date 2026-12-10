# frozen_string_literal: true

require_relative("../../support/init_session")

# Checks what `pym init` does with an answer that fails the checks of
# `pym verify`, with a flag that answers a question, and with what ends the
# questions before it writes a file.
class CLIInitRefusalQuestionsTest < Minitest::Test
  parallelize_me!

  include InitSession

  def test_an_answer_that_is_refused_is_asked_again_with_the_message_of_pym_verify
    session = asking("cucumber", "rspec", "")

    assert_equal("#{RUNNER}#{UNKNOWN_RUNNER}#{RUNNER}#{REPORTERS}", session.err)
    assert_equal("rspec", written(session)[:testRunner])
  end

  def test_a_reporter_that_is_refused_is_asked_again_with_the_message_of_pym_verify
    session = asking("", "dots", "json")
    message = %(pym has no reporter named "dots". ) +
      %(The reporters option takes "clear-text", "progress", "json", "html", and "dashboard".\n)

    assert_equal("#{RUNNER}#{REPORTERS}#{message}#{REPORTERS}", session.err)
    assert_equal(%w[json], written(session)[:reporters])
  end

  def test_a_project_with_neither_folder_or_both_has_no_default_and_an_empty_answer_is_refused
    session = asking("", "minitest", "", files: { "test/": false })
    message = %(pym has no test runner named "". The test-runner option takes "minitest" and "rspec".\n)
    question = "Test runner (minitest or rspec): "

    assert_equal("#{question}#{message}#{question}#{REPORTERS}", session.err)
    assert_equal("minitest", written(session)[:testRunner])
  end

  def test_an_answer_that_is_not_utf8_is_refused_as_a_flag_that_is_not_utf8_is_and_asked_again
    session = asking("x\xFF", "rspec", "json\xFF", "json")
    runner = %("test-runner" in your answer has the value "x\\xFF", which isn't valid UTF-8.\n)
    reporters = %("reporters" in your answer has the value "json\\xFF", which isn't valid UTF-8.\n)

    assert_equal("#{RUNNER}#{runner}#{RUNNER}#{REPORTERS}#{reporters}#{REPORTERS}", session.err)
    assert_equal({ testRunner: "rspec", reporters: %w[json] }, written(session))
  end

  def test_a_flag_answers_its_question_and_the_other_is_still_asked
    session = asking("json", argv: %w[init --test-runner rspec])

    assert_equal([REPORTERS, 1], [session.err, session.terminal.asked])
    assert_equal({ testRunner: "rspec", reporters: %w[json] }, written(session))
  end

  def test_a_flag_for_each_question_leaves_nothing_to_ask
    session = asking(argv: %w[init --test-runner rspec --reporters json])

    assert_equal([0, 0, ""], [session.status, session.terminal.asked, session.err])
  end

  def test_no_input_asks_nothing_on_a_terminal_and_writes_what_a_run_without_a_terminal_writes
    session = asking(argv: %w[init --no-input])

    assert_equal([0, 0, ""], [session.status, session.terminal.asked, session.err])
    assert_equal(pym("init").files, session.files)
  end

  def test_a_flag_that_is_refused_stops_it_before_it_asks
    session = asking(argv: %w[init --reporters dots])

    assert_equal([2, 0, {}], [session.status, session.terminal.asked, session.files])
  end

  def test_a_configuration_file_that_exists_stops_it_before_it_asks
    session = asking(files: { FILE => "andon 50\n" })

    assert_equal([2, 0, { FILE => "andon 50\n" }], [session.status, session.terminal.asked, session.files])
  end

  def test_a_configuration_file_that_appears_while_it_asks_stops_it_before_it_writes_and_stays_as_it_was
    appears = -> (root, nth) { write_file(root, FILE, "andon 50\n") if nth == 2 }
    session = asking("", "", meanwhile: appears)
    message = "#{FILE} already exists, so nothing was written. Delete it first.\n"

    assert_equal(
      [2, "#{RUNNER}#{REPORTERS}#{message}", { FILE => "andon 50\n" }, ""],
      [session.status, session.err, session.files, session.out]
    )
  end

  def test_ctrl_c_at_the_first_question_writes_nothing_and_ends_as_a_signal_ends_pym_verify
    session = asking(Interrupt.new)

    assert_equal([130, "#{RUNNER}Stopped by INT.\n", {}, ""], [session.status, session.err, session.files, session.out])
  end

  def test_ctrl_c_at_a_later_question_writes_nothing_either
    session = asking("rspec", Interrupt.new)

    assert_equal([130, {}], [session.status, session.files])
  end

  def test_input_that_ends_at_a_question_stops_it_with_status_two_and_writes_nothing
    session = asking("rspec")
    message = "The input ended before every question had an answer, so nothing was written.\n"

    assert_equal([2, "#{RUNNER}#{REPORTERS}#{message}", {}], [session.status, session.err, session.files])
  end

  private def write_file(root, name, text)
    FileUtils.mkdir_p(File.dirname(File.join(root, name)))
    File.write(File.join(root, name), text)
  end
end
