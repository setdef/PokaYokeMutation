# frozen_string_literal: true

require_relative("../../../../support/dashboard_requests")

# Checks what the upload makes of each answer of the dashboard.
class DashboardAnswerTest < Minitest::Test
  parallelize_me!

  include DashboardRequests

  def test_an_answer_of_401_names_the_variable_that_holds_the_key
    assert_equal(
      "The dashboard answered 401 Unauthorized to PUT #{url('unauthorized')}. " \
        "Check the API key in the STRYKER_DASHBOARD_API_KEY environment variable.",
      failure(url("unauthorized"))
    )
  end

  def test_any_other_answer_that_isnt_success_gives_its_code_and_body
    assert_equal(
      "The dashboard answered 500 to PUT #{url('error')}. Its answer: Internal server error",
      failure(url("error"))
    )
  end

  def test_shows_what_a_terminal_could_act_on_in_an_answer_as_escapes_and_cuts_it_short
    assert_equal(
      "The dashboard answered 500 to PUT #{url('terminal')}. Its answer: \\e[2Jgone\\n#{'x' * 291}",
      failure(url("terminal"))
    )
  end

  def test_follows_no_redirect_so_the_key_goes_only_where_it_was_sent
    assert_equal(
      ["The dashboard answered 307 to PUT #{url('redirect')}. Its answer: ", 1],
      [failure(url("redirect")), requests("redirect").size]
    )
  end

  def test_a_success_whose_body_has_no_href_is_a_failure
    answers = { :text => "not json", :list => "[]", :number => %({"href":3}), :empty => "{}" }
    answers["control"] = JSON.generate({ href: "\e[2J" })
    message = "The dashboard answered 200 to PUT %<url>s, but its answer isn't a JSON object with an href: %<body>s"

    assert_equal(
      answers.map { |scenario, body| format(message, url: url(scenario), body:) },
      answers.keys.map { |scenario| failure(url(scenario)) }
    )
  end
end
