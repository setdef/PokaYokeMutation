# frozen_string_literal: true

require_relative("../support/rails_project")
require_relative("../support/red_rabbit_judgments")
require_relative("../test_helper")

# Runs `pym verify` as a user runs it, in a fresh process, on a Rails 8.1 app
# with a test class that Rails parallelizes and one that Rails isolates, which
# Rails runs in a forked child where Ruby has fork, and in a new Ruby process
# where it hasn't. The tests run the app in processes of their own, and the
# gems it needs are the ones that the bundle locks, so none reaches the
# network.
class EndToEndRailsTest < Minitest::Test
  include RedRabbitJudgments
  include RailsProject

  parallelize_me!

  FORKS = Process.respond_to?(:fork)
  # What a fork's two tests print and the observer hears, in the order given
  # below.
  RAN = [
    "started #{ISOLATED}",
    "ran test_taxes_an_amount",
    "finished #{ISOLATED} passed",
    "started #{PARALLEL}",
    "ran test_discounts_a_large_amount",
    "finished #{PARALLEL} passed",
  ].freeze
  PRICE_FILE = "app/models/price.rb"
  REJECTED = {
    [PRICE_FILE, 3] => [["Killed", [PARALLEL], [PARALLEL]]],
    [PRICE_FILE, 7] => [["Killed", [ISOLATED], [ISOLATED]]],
  }.freeze
  REFUSED = "IsolatedPriceTest includes ActiveSupport::Testing::Isolation, so Rails runs its poka-yokes"
  private_constant(:FORKS, :REJECTED, :PRICE_FILE, :RAN, :REFUSED)

  # Where the system has no fork, the app's test classes can't load, and the
  # run that the next test checks is the one that refuses them, so this test
  # leaves Rails to start once.
  def test_each_chosen_poka_yoke_of_the_app_runs_once_in_its_turn
    lines = FORKS ? rails_chosen(ISOLATED, PARALLEL) : rails_run(forkless: true).err.lines

    FORKS ? assert_equal(RAN, lines) : assert_includes(lines.join, REFUSED)
  end

  def test_each_red_rabbit_has_controls_and_is_rejected_by_the_only_poka_yoke_that_reaches_it
    outcome = rails_run(forkless: !FORKS)

    FORKS ? assert_rejected_by_their_own(outcome) : assert_equal(2, outcome.status)
  end

  def test_a_run_where_ruby_has_no_fork_stops_and_says_isolated_poka_yokes_cant_run_there
    outcome = rails_run(forkless: true)

    assert_equal([2, ""], [outcome.status, outcome.out])
    assert_includes(outcome.err, REFUSED)
    refute_bug_report(outcome.err, "SubprocessCrashed", "failed to load")
  end

  # Only the red rabbits with controls, by the file and line they change.
  private def assert_rejected_by_their_own(outcome)
    reached = outcome.report["files"][PRICE_FILE]["mutants"].select { |red_rabbit| red_rabbit["coveredBy"] }

    assert_equal([0, REJECTED], [outcome.status, judged_in_files(PRICE_FILE => reached)])
  end
end
