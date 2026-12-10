# frozen_string_literal: true

require_relative("../support/minitest_hook")
require_relative("../support/rails_fixtures_project")
require_relative("../test_helper")

# Runs `pym verify` as a user runs it, in a fresh process, on a Rails 8.1 app
# with ActiveRecord on SQLite, Minitest tests that count on a fixture that
# `fixtures :all` loads, and the test helper that the docs show with its
# `before_setup` hook, which the test takes from the how-to for a Rails app, as
# it takes the form that the page shows as wrong. The run happens where Ruby has fork
# and where it hasn't, which the tests check by taking fork out of Ruby, as a
# system with no fork, such as Windows, has it taken out already. The tests
# run the app in processes of their own, and the gems it needs are the ones
# that the bundle locks, so none reaches the network or a database server.
class EndToEndRailsDatabaseTest < Minitest::Test
  include RailsFixturesProject

  parallelize_me!

  MODEL = "app/models/product.rb"
  PRICE = "ProductTest#test_takes_ten_off_the_price"
  BULK = "ProductTest#test_is_bulk_from_a_hundred"
  # Each red rabbit's status, `coveredBy`, and `killedBy` in the JSON log, by
  # the file and line of the model that it changes, apart from the red rabbits
  # that the configuration leaves out.
  JUDGED = {
    [MODEL, 3] => [["Killed", [PRICE], [PRICE]]],
    [MODEL, 7] => [["Killed", [BULK], [BULK]], ["Survived", [BULK], nil]],
  }.freeze
  FOUR_AT_ONCE = ["--concurrency", "4"].freeze
  LOCKED = "database is locked"
  private_constant(:BULK, :FOUR_AT_ONCE, :JUDGED, :LOCKED, :MODEL, :PRICE)

  def test_runs_at_the_same_moment_judge_each_red_rabbit_where_ruby_has_fork
    assert_judged(forkless: false)
  end

  def test_runs_at_the_same_moment_judge_each_red_rabbit_where_ruby_has_no_fork
    assert_judged(forkless: true)
  end

  def test_a_setup_block_in_place_of_the_hook_fails_the_green_rabbit_test_where_ruby_has_fork
    assert_green_rabbit_test_fails(forkless: false)
  end

  def test_a_setup_block_in_place_of_the_hook_fails_the_green_rabbit_test_where_ruby_has_no_fork
    assert_green_rabbit_test_fails(forkless: true)
  end

  private def assert_judged(forkless:)
    outcome = fixtures_rails_run(MinitestHook.new.right, *FOUR_AT_ONCE, forkless:)

    assert_equal([0, JUDGED], [outcome.status, judged_by_line(outcome.report)])
    refute_locked(outcome)
  end

  # The page says that Rails has loaded the fixtures into the database in
  # `database.yml` by then, so a test that counts on them fails.
  private def assert_green_rabbit_test_fails(forkless:)
    outcome = fixtures_rails_run(MinitestHook.new.wrong, *FOUR_AT_ONCE, forkless:)

    assert_equal([2, nil], [outcome.status, outcome.report])
    assert_match(/False alarm in the green rabbit test: the poka-yoke ProductTest#test_\w+ rejected/, outcome.err)
    assert_includes(outcome.err, "ActiveRecord::RecordNotFound")
  end

  private def refute_locked(outcome)
    refute_includes([outcome.out, outcome.err, outcome.report.to_json].join, LOCKED)
  end
end
