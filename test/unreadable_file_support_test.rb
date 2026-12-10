# frozen_string_literal: true

require_relative "support/unreadable_file"
require_relative "test_helper"
require "minitest/mock"
require "tmpdir"

# How the tests that need a file nobody can read start where the account is
# root, which reads every file: the suite ends at once and says why. And how a
# test gives the permission back, so that no file stays behind that a workspace
# can't delete.
#
# This class runs serially because its tests capture standard output and standard error, which every thread shares.
class UnreadableFileSupportTest < Minitest::Test
  include UnreadableFile::GivenBack

  def test_where_the_account_is_root_the_suite_ends_and_says_why
    Dir.mktmpdir("pym-unreadable-support-") do |folder|
      error = nil
      _, printed = capture_io do
        error = assert_raises(SystemExit) { UnreadableFile.make(File.join(folder, "a"), root: true) }
      end

      refute_predicate(error, :success?)
      assert_match(/need an account that isn't root, because root reads every file/, printed)
    end
  end

  # Yields the path of a file with content in a folder that goes when the block ends.
  def with_a_file(content = "kept")
    Dir.mktmpdir("pym-unreadable-support-") do |folder|
      path = File.join(folder, "a")
      File.write(path, content)
      yield(path)
    end
  end

  def test_a_file_that_was_made_unreadable_is_readable_once_the_permission_is_given_back
    with_a_file do |path|
      make_unreadable(path)
      assert_raises(Errno::EACCES) { File.read(path) }
      UnreadableFile.give_back(path)

      assert_equal("kept", File.read(path))
    end
  end

  # Runs the block as a test of a class that includes the support. The class is no test of the suite, so it leaves
  # the suite's list of them.
  def run_a_test_that(&body)
    made = Class.new(Minitest::Test) do
      include UnreadableFile::GivenBack

      define_method(:test_it, &body)
    end
    Minitest::Runnable.runnables.delete(made)
    made.new("test_it").run
  end

  def test_a_test_that_makes_a_file_unreadable_gives_it_back_when_it_ends
    with_a_file do |path|
      run_a_test_that { make_unreadable(path) }

      assert_equal("kept", File.read(path))
    end
  end

  def test_a_test_that_fails_after_it_makes_a_file_unreadable_still_gives_it_back
    with_a_file do |path|
      run_a_test_that do
        make_unreadable(path)

        flunk("The test failed.")
      end

      assert_equal("kept", File.read(path))
    end
  end

  # Minitest passes a signal through without running a test's teardown hooks, so the support gives the permission
  # back as the test's run ends, too.
  def test_a_test_that_a_signal_interrupts_still_gives_the_file_back
    with_a_file do |path|
      assert_raises(Interrupt) do
        run_a_test_that do
          make_unreadable(path)

          raise(Interrupt)
        end
      end

      assert_equal("kept", File.read(path))
    end
  end

  # The result of a test that makes the paths unreadable and then fails, while the system won't give the permission
  # back for any of them. The permission comes back afterwards, for the folder to go.
  def result_of_a_failing_test_that_cannot_give_back(*paths)
    refusing = -> (path) { raise(SystemCallError, "refused #{path}") }
    UnreadableFile.stub(:give_back, refusing) do
      run_a_test_that do
        paths.each { |path| make_unreadable(path) }

        flunk("The test failed.")
      end
    end
  ensure
    paths.each { |path| UnreadableFile.give_back(path) }
  end

  # The result still holds the test's own failure and the refusal, and `run` doesn't raise in its place.
  def test_paths_that_the_system_will_not_give_back_leave_the_result_of_the_test_whole
    with_a_file do |path|
      other = "#{path}-other"
      File.write(other, "kept")
      result = result_of_a_failing_test_that_cannot_give_back(path, other)

      assert_equal([Minitest::Assertion, Minitest::UnexpectedError], result.failures.map(&:class))
    end
  end

  def test_a_test_that_deletes_the_file_it_made_unreadable_ends_without_an_error
    with_a_file do |path|
      result = run_a_test_that do
        make_unreadable(path)
        File.delete(path)
      end

      assert_predicate(result, :passed?)
    end
  end
end
