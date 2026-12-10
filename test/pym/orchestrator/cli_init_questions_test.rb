# frozen_string_literal: true

require_relative("../../support/init_session")

# Checks what `pym init` asks when standard input is a terminal: the
# questions, their defaults, and how an answer takes their place.
class CLIInitQuestionsTest < Minitest::Test
  parallelize_me!

  include InitSession

  def test_it_asks_for_the_test_runner_and_the_reporters_with_the_default_of_each_shown
    session = asking("", "")

    assert_equal([0, "#{RUNNER}#{REPORTERS}"], [session.status, session.err])
    assert_equal({ testRunner: "minitest", reporters: %w[clear-text progress html] }, written(session))
  end

  def test_an_empty_answer_takes_the_default_and_an_answer_takes_its_place
    session = asking("rspec", "json,html")

    assert_equal({ testRunner: "rspec", reporters: %w[json html] }, written(session))
  end

  def test_none_as_the_answer_for_the_reporters_writes_an_empty_list
    assert_equal({ testRunner: "rspec", reporters: [] }, written(asking("rspec", "none")))
  end

  def test_a_name_with_white_space_around_it_is_the_name
    session = asking("  rspec  ", " json , html ")

    assert_equal({ testRunner: "rspec", reporters: %w[json html] }, written(session))
  end

  def test_the_default_test_runner_is_the_one_that_pym_verify_chooses
    session = asking("", "", files: { "spec/": nil, "test/": false })

    assert_equal("Test runner (minitest or rspec) [rspec]: ", session.err[/\A.*?: /])
    assert_equal("rspec", written(session)[:testRunner])
  end

  def test_the_questions_go_to_standard_error_and_what_it_wrote_goes_to_standard_output
    session = asking("", "")

    assert_match(%r{\AWrote \.config/pym/config\.kdl, with }, session.out)
    refute_includes(session.out, "Test runner")
  end
end
