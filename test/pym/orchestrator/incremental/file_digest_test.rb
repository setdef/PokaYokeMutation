# frozen_string_literal: true

require_relative("../../../test_helper")
require "pathname"
require "pym/orchestrator/incremental/file_digest"
require "pym/orchestrator/incremental/test_files"

module PokaYokeMutation
  # Checks that a path that isn't absolute is no file of the project, even when
  # a file is at it from the working directory, because a feature that Ruby
  # provides with no file, such as `enumerator.so`, is a name and no path.
  class FileDigestTest < Minitest::Test
    parallelize_me!

    # This file's path from the working directory, whichever path the test
    # runner gave to load it.
    RELATIVE = Pathname.new(File.expand_path(__FILE__)).relative_path_from(Pathname.pwd).to_s
    private_constant(:RELATIVE)

    def test_a_relative_path_is_no_file_even_when_a_file_is_at_it_from_the_working_directory
      digest = Orchestrator::Incremental::FileDigest.new

      assert_equal(digest.of("enumerator.so"), digest.of(RELATIVE))
    end

    def test_a_relative_path_is_left_as_it_is_even_when_a_file_is_at_it_from_the_working_directory
      assert_equal(RELATIVE, Orchestrator::Incremental::TestFiles.real(RELATIVE))
    end
  end
end
