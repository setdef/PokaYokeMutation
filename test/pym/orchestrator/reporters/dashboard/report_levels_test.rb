# frozen_string_literal: true

require_relative("../../../../support/ci_environments")
require_relative("../../../../support/dashboard_reporting")

module PokaYokeMutation
  # Checks which log levels let the dashboard reporter's two lines through.
  class DashboardReportLevelsTest < Minitest::Test
    parallelize_me!

    include DashboardReporting

    def test_says_why_it_sent_nothing_at_warn
      lines, = run_with(env: {}, level: "warn")

      assert_equal([NOT_SENT], lines)
    end

    def test_leaves_that_reason_out_above_warn
      lines, = run_with(env: {}, level: "error")

      assert_empty(lines)
    end

    def test_says_where_the_log_is_whatever_the_log_level
      lines, = run_with(level: "off")

      assert_equal(["Log available at: https://dashboard.test/reports/shop"], lines)
    end
  end
end
