# frozen_string_literal: true

require_relative("../support/rspec_rails_project")
require_relative("../test_helper")

# Runs `pym verify` as a user runs it, in a fresh process, with the `rspec`
# test runner on a Rails 8.1 app whose specs use rspec-rails: a model spec and
# a request spec, in a transaction that rolls back each example's rows, on a
# SQLite database of each process's own, with the hook that the user docs
# show, which the test takes from the how-to for a Rails app. Each spec rejects the red
# rabbits that only it reaches and falsely accepts one. The verification
# happens where Ruby has fork and where it hasn't, which the tests check by
# taking fork out of Ruby, as a system with no fork, such as Windows, has it
# taken out already. The tests run the app in processes of their own, and the
# gems it needs are the ones that the bundle locks, so none reaches the
# network or a database server.
class EndToEndRSpecRailsTest < Minitest::Test
  include RSpecRailsProject

  parallelize_me!

  # Each red rabbit's status, `coveredBy`, and `killedBy` in the JSON log, by
  # the file and line it changes, apart from the red rabbits that the
  # configuration leaves out.
  JUDGED = {
    ["app/models/product.rb", 3] => [["Killed", [MODEL_SPEC], [MODEL_SPEC]]],
    ["app/models/product.rb", 7] => [["Killed", [MODEL_SPEC], [MODEL_SPEC]], ["Survived", [MODEL_SPEC], nil]],
    ["app/controllers/products_controller.rb", 3] => [["Killed", [REQUEST_SPEC], [REQUEST_SPEC]]],
    ["app/controllers/products_controller.rb", 4] => [["Killed", [REQUEST_SPEC], [REQUEST_SPEC]]],
    ["app/controllers/products_controller.rb", 8] => [
      ["Killed", [REQUEST_SPEC], [REQUEST_SPEC]], ["NoCoverage", nil, nil], ["Survived", [REQUEST_SPEC], nil]
    ],
  }.freeze
  # The red rabbit tests go four at once, each on a database of its own, which
  # the spec helper connects to in the test's process. On one database file,
  # two examples that write to it at once make one fail with
  # SQLite3::BusyException, which rejects the red rabbit that it ran with.
  FOUR_AT_ONCE = ["--concurrency", "4"].freeze
  private_constant(:FOUR_AT_ONCE, :JUDGED)

  def test_a_run_where_ruby_has_fork_rejects_and_leaves_what_each_spec_should
    assert_judged(rspec_rails_run(*FOUR_AT_ONCE))
  end

  def test_a_run_where_ruby_has_no_fork_rejects_and_leaves_what_each_spec_should
    assert_judged(rspec_rails_run(*FOUR_AT_ONCE, forkless: true))
  end

  private def assert_judged(outcome)
    assert_equal([0, JUDGED], [outcome.status, judged_by_line(outcome.report)])
  end
end
