# frozen_string_literal: true

require_relative("../../../support/sample_values")
require_relative("../../../test_helper")
require "fileutils"
require "pym/orchestrator/incremental/loaded_files"
require "pym/orchestrator/incremental/test_files"
require "tmpdir"

module PokaYokeMutation
  # Checks that the fingerprint of the files that the green rabbit test's
  # process loaded changes when one of their bytes does, and with which files
  # they are, and that the test files count apart from them, each with its
  # digest.
  class LoadedFilesTest < Minitest::Test
    parallelize_me!

    include SampleValues

    def setup
      @root = Dir.mktmpdir("pym-loaded-files-")
      @helper = File.join(@root, "test", "test_helper.rb")
      FileUtils.mkdir_p(File.join(@root, "test", "shop"))
      File.write(@helper, "require \"minitest/autorun\"\n")
      File.write(File.join(@root, sample_poka_yoke.file), "class Shop::DiscountTest; end\n")
    end

    def teardown
      FileUtils.remove_entry(@root)
    end

    def found(loaded)
      SharedKernel::Verification::GreenRabbitTestResult.new(**green_rabbit_test_result.to_h, files_loaded: loaded)
    end

    def digest_of(read)
      read ? [Orchestrator::Incremental::FileDigest.new(read)] : []
    end

    def tests_files_of(_loaded = [], digest: nil)
      rests_on = { sample_poka_yoke.id => [sample_poka_yoke.file] }
      Orchestrator::Incremental::TestFiles.new(@root, rests_on, *digest_of(digest))
    end

    def fingerprint(loaded = [@helper, "enumerator.so"], digest: nil)
      Orchestrator::Incremental::LoadedFiles.new(found(loaded), tests_files_of(loaded), *digest_of(digest)).fingerprint
    end

    def the_test_file
      File.join(@root, sample_poka_yoke.file)
    end

    def change_the_test_file
      File.write(the_test_file, "class Shop::DiscountTest; def x; end; end\n")
    end

    def test_unchanged_files_give_the_same_fingerprint
      assert_equal(fingerprint, fingerprint)
    end

    def test_a_changed_byte_of_a_loaded_file_changes_the_fingerprint
      before = fingerprint
      File.write(@helper, "require \"minitest/autorun\" \n")

      refute_equal(before, fingerprint)
    end

    def test_a_changed_test_file_changes_its_digest_among_the_poka_yokes_files_and_not_the_fingerprint
      before = fingerprint
      tests = tests_files_of.digests
      change_the_test_file

      assert_equal([[sample_poka_yoke.file], before], [tests.keys, fingerprint])
      refute_equal(tests, tests_files_of.digests)
    end

    def test_a_test_file_that_a_require_loaded_counts_among_the_poka_yokes_files_alone
      before = fingerprint([@helper, the_test_file])
      change_the_test_file

      assert_equal(before, fingerprint([@helper, the_test_file]))
    end

    def test_a_test_file_that_loaded_under_another_path_to_it_counts_among_the_poka_yokes_files_alone
      link = "#{@root}-link"
      File.symlink(@root, link)
      before = fingerprint([@helper, File.join(link, sample_poka_yoke.file)])
      change_the_test_file

      assert_equal(before, fingerprint([@helper, File.join(link, sample_poka_yoke.file)]))
    ensure
      File.unlink(link)
    end

    def test_the_order_of_the_files_and_a_file_that_is_listed_twice_is_no_change
      assert_equal(fingerprint([@helper, "enumerator.so"]), fingerprint(["enumerator.so", @helper, @helper]))
    end

    def test_the_same_bytes_under_another_path_change_the_fingerprint
      copy = File.join(@root, "test", "zz_copy.rb")
      FileUtils.cp(@helper, copy)

      refute_equal(fingerprint([@helper]), fingerprint([copy]))
    end

    def test_another_loaded_file_changes_the_fingerprint
      refute_equal(fingerprint([@helper]), fingerprint([@helper, File.join(@root, "lib", "late.rb")]))
    end

    def test_a_file_that_can_not_be_read_matches_no_other_fingerprint_or_digest
      unreadable = -> (_path) { raise(Errno::EACCES, "test/test_helper.rb") }

      refute_equal(fingerprint(digest: unreadable), fingerprint(digest: unreadable))
      refute_equal(tests_files_of(digest: unreadable).digests, tests_files_of(digest: unreadable).digests)
    end
  end
end
