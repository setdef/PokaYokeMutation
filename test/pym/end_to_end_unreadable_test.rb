# frozen_string_literal: true

require_relative("../support/unreadable_file")
require_relative("../support/whole_runs")
require_relative("../test_helper")

# Runs `pym verify` as a user runs it, on projects with a file that the
# account running the command has no permission to read, which the run must
# refuse by name, as a plain message and not a bug report, before it reads the
# file as source or loads it as a test.
class EndToEndUnreadableTest < Minitest::Test
  include WholeRuns
  include UnreadableFile::GivenBack

  parallelize_me!

  UNREADABLE = "a file that the account running this command has no permission to read"
  private_constant(:UNREADABLE)

  def run_without_permission(name, project, *flags)
    run_in_copy(project, *flags) { |root| make_unreadable(File.join(root, name)) }
  end

  def assert_refused(outcome, name)
    assert_equal([2, ""], [outcome.status, outcome.out])
    assert_includes(outcome.err, %(A pattern matches "#{name}", #{UNREADABLE}))
    refute_bug_report(outcome.err, "EACCES")
  end

  def test_a_source_file_that_the_account_cant_read_stops_the_run_naming_the_file
    assert_refused(run_without_permission("lib/shop/refund.rb", "sample_project"), "lib/shop/refund.rb")
  end

  def test_a_minitest_test_file_that_the_account_cant_read_stops_the_run_naming_the_file
    assert_refused(run_without_permission("test/shop_test.rb", "sample_project"), "test/shop_test.rb")
  end

  def test_an_rspec_spec_file_that_the_account_cant_read_stops_the_run_naming_the_file
    outcome = run_without_permission(
      "spec/shop_spec.rb", %w[sample_project sample_rspec_project], "--rspec.test-files", "spec/**/*_spec.rb"
    )

    assert_refused(outcome, "spec/shop_spec.rb")
  end
end
