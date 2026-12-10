# frozen_string_literal: true

require_relative("../../../support/sample_values")
require_relative("../../../support/store_run")
require_relative("../../../test_helper")
require "fileutils"

module PokaYokeMutation
  # Checks that a store recalls a rerun, and says why, when its file holds no
  # stored results that this version can read.
  class StoreUnusableTest < Minitest::Test
    parallelize_me!

    include SampleValues
    include StoreRun

    def test_a_folder_in_the_files_place_recalls_a_rerun_that_says_the_path_is_no_file
      FileUtils.mkdir_p(path)

      assert_match(/: the path isn't a file\.\z/, @store.recall([red_rabbit_test], evidence).line)
    end

    def test_a_file_that_holds_no_stored_run_recalls_a_rerun_that_says_so
      FileUtils.mkdir_p(File.dirname(path))
      File.write(path, "{")

      assert_match(
        /: pym can't read stored results from the file \(JSON::ParserError: /,
        @store.recall([red_rabbit_test], evidence).line
      )
    end

    def test_a_file_that_stores_results_in_the_names_of_mutation_testing_recalls_a_rerun_that_says_so
      stored_with_renamed(%w[rejected_by killed_by controls covered_by Rejected Killed])

      assert_match(
        /: pym can't read stored results from the file \(ArgumentError: /,
        @store.recall([red_rabbit_test], evidence).line
      )
    end

    def test_a_file_that_stores_results_in_the_names_of_before_the_red_rabbit_rename_recalls_a_rerun_that_says_so
      stored_with_renamed(
        %w[green_rabbit_test dry_run poka_yokes tests red_rabbit mutant poka_yokes_completed tests_completed]
      )

      assert_match(
        /: pym can't read stored results from the file \(ArgumentError: /,
        @store.recall([red_rabbit_test], evidence).line
      )
    end

    # Stores a run, then renames the quoted words of the file, given as
    # pairs of the current word and the word to write in its place.
    def stored_with_renamed(pairs)
      rerun_with(@store.recall([red_rabbit_test], evidence))
      renamed = pairs.each_slice(2).reduce(File.read(path)) do |text, (now, before)|
        text.gsub("\"#{now}\"", "\"#{before}\"")
      end
      File.write(path, renamed)
    end
  end
end
