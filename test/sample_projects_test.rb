# frozen_string_literal: true

require_relative("support/sample_projects")
require_relative("test_helper")
require "securerandom"

# Whether the runs that tests share are told apart by everything that sets
# one apart from another. A stand-in takes the place of the run in a copy of
# the project, so no test here starts `pym verify`.
class SampleProjectsTest < Minitest::Test
  include SampleProjects

  parallelize_me!

  # Gives what the block that prepares the copy gives, or the project.
  def run_in_copy(project, *, **)
    block_given? ? yield(project) : project
  end

  # The runs that tests share are the suite's, so each test asks for a project
  # of its own.
  def project
    "project-#{SecureRandom.hex(4)}"
  end

  def test_two_runs_that_differ_only_in_how_they_are_prepared_are_two_runs
    where = project
    first = shared_run(where, prepared_by: :first) { :first }

    assert_equal(%i[first second], [first, shared_run(where, prepared_by: :second) { :second }])
  end

  def test_two_asks_that_are_prepared_in_the_same_way_share_one_run
    where = project
    prepared = []
    2.times { shared_run(where, prepared_by: :same) { prepared << :ran } }

    assert_equal([:ran], prepared)
  end

  def test_a_block_that_nothing_names_is_refused
    error = assert_raises(ArgumentError) { shared_run(project) { :prepared } }

    assert_equal("A block that prepares the copy needs prepared_by.", error.message)
  end

  def test_a_run_with_no_block_needs_no_name
    where = project

    assert_equal(where, shared_run(where))
  end

  def test_a_test_class_that_starts_no_run_takes_no_slot_of_the_runs
    refute_includes(self.class.ancestors, RunLimits::SLOTS)
  end
end
