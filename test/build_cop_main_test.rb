# frozen_string_literal: true

require_relative "support/build_cop_case"

# The command that .github/scripts/build-cop.sh runs: it gives the cop's step
# as lines for GITHUB_OUTPUT, and ends the run with a failure of GitHub's API
# as an error annotation.
#
# This class runs serially because FakeGitHub replaces `Net::HTTP.start` and `$stderr`, which every thread shares, and
# its tests capture standard output and standard error, which every thread shares.
class BuildCopMainTest < Minitest::Test
  include BuildCopCase

  def test_gives_the_step_as_lines_for_github_output
    given = nil
    serve(ci_run("a", 1, "success"), ci_run("f", 2, "success")) { given = run_main({}) }

    assert_equal(
      "action=none\ncommit=\nrun=\nreason=no run on trunk since #{commit('f')}'s green one is red\n",
      given
    )
  end

  # E's run is red and F reverts D, which E's run covers: the file of reverts
  # says so, as the script writes it.
  def test_reads_the_reverts_among_the_commits_from_its_file
    given = nil
    serve(ci_run("a", 1, "success"), ci_run("e", 2, "failure")) do
      given = run_main({}, reverts: "#{commit('f')} #{commit('d')}\n")
    end

    assert_match(/\Aaction=none\n.*settled/m, given)
  end

  def test_a_blank_line_in_the_file_of_commits_is_no_commit
    given = nil
    commits = COMMITS.reverse.insert(3, "").join("\n")
    serve(*red_batch("a")) { given = run_main({}, commits:) }

    assert_includes(given, "action=bisect\ncommit=#{commit('c')}\n")
  end

  # No route answers 404 to every request.
  def test_ends_the_run_with_the_message_of_a_failure_of_the_api
    assert_match(/\AGitHub's API answered 404/, failing_main({}))
  end

  def test_the_message_is_an_error_annotation_inside_github_actions
    assert_match(/\A::error::GitHub's API answered 404/, failing_main(GITHUB_ACTIONS: "true"))
  end

  private def failing_main(extra)
    _out, err = capture_io do
      github_serving({}) { assert_raises(SystemExit) { run_main(extra) } }
    end
    err
  end
end
