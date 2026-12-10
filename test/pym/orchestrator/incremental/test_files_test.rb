# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/orchestrator/incremental/test_files"

module PokaYokeMutation
  # Checks which files a set of tests rests on that the run reads: every one
  # of them, once.
  class TestFilesTest < Minitest::Test
    parallelize_me!

    # Stands for FileDigest: gives the name of the file that it is asked about.
    class Names
      def of(path)
        File.basename(path)
      end
    end

    def test_every_file_that_a_poka_yoke_rests_on_is_read_and_no_file_twice
      pairs = [
        ["a", %w[spec/shared_spec.rb spec/tax_spec.rb]],
        ["b", %w[spec/own_spec.rb]],
        ["c", %w[spec/own_spec.rb]],
      ]
      digests = Orchestrator::Incremental::TestFiles.new(Dir.pwd, pairs.to_h, Names.new).digests

      assert_equal(%w[spec/shared_spec.rb spec/tax_spec.rb spec/own_spec.rb], digests.keys)
      assert_equal(%w[shared_spec.rb tax_spec.rb own_spec.rb], digests.values)
    end
  end
end
