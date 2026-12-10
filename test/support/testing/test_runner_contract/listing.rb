# frozen_string_literal: true

require_relative("../../../test_helper")
require_relative "sample"

module PokaYokeMutation
  module Testing
    module TestRunnerContract
      module Listing
        include Sample

        def test_load_poka_yokes_returns_each_sample_poka_yoke_once
          ids = runner_under_test.load_poka_yokes.map(&:id)

          assert_empty(sample_poka_yoke_ids.values - ids)
          assert_equal(ids.uniq, ids)
        end

        def test_load_poka_yokes_runs_no_poka_yoke
          runner_under_test.load_poka_yokes

          assert_empty(SampleRuns.take)
        end

        def test_loaded_files_are_absolute_paths
          files = loaded_runner.loaded_files

          assert_equal([true] * files.size, files.map { |path| File.absolute_path?(path) })
        end

        def test_each_result_holds_the_poka_yoke_that_load_poka_yokes_returned
          poka_yokes = run_roles(*ROLES, bail: false).map(&:poka_yoke)

          assert_empty(poka_yokes - runner_under_test.load_poka_yokes)
        end
      end
    end
  end
end
