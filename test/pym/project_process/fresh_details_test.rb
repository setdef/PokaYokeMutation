# frozen_string_literal: true

require_relative("../../test_helper")
require "pym/project_process/fresh_details"

module PokaYokeMutation
  # The details on a fresh process's command line: the run's file, the
  # results' file, the folder of the records of the process groups that the
  # poka-yokes start, which a process given only two details lacks, and the
  # most red rabbit tests that each worker beside it runs, 1 unless a fourth
  # detail says otherwise.
  class FreshDetailsTest < Minitest::Test
    parallelize_me!

    def recording(details)
      *paths, groups, _ = ProjectProcess::FreshDetails.of(details)
      [paths, groups.instance_variable_get(:@recorded).recording?]
    end

    def test_a_third_detail_is_the_folder_of_the_records
      assert_equal([%w[0.run 0.results], true], recording(%w[0.run 0.results groups]))
    end

    def test_without_a_third_detail_nothing_is_recorded
      assert_equal([%w[0.run 0.results], false], recording(%w[0.run 0.results]))
    end

    def test_a_fourth_detail_is_the_most_red_rabbit_tests_that_each_worker_runs
      limits = [%w[0.run 0.results groups 0], %w[0.run 0.results groups]].map do |details|
        ProjectProcess::FreshDetails.of(details).last.limit
      end

      assert_equal([0, 1], limits)
    end
  end
end
