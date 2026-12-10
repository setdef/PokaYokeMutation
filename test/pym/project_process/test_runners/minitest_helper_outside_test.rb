# frozen_string_literal: true

require_relative("../../../support/minitest_project")
require_relative("../../../support/unreadable_file")
require "pym/shared_kernel/generic/unsupported_error"

module PokaYokeMutation
  # Checks that the test helper, which the `minitest` test runner loads first
  # whatever `testFiles` holds, stays inside the project's root as a test file
  # does, and gets a message that names it as the test helper when it can't be
  # loaded, because no pattern matches it.
  #
  # This class runs serially because its tests load test projects into this process, where their classes and the test
  # framework's settings stay for every thread.
  class MinitestHelperOutsideTest < Minitest::Test
    include MinitestProject
    include UnreadableFile::GivenBack

    HELPER = "test/test_helper.rb"
    # No default pattern, so that no pattern matches the helper.
    FILES = ["test/*_test.rb"].freeze
    private_constant(:HELPER, :FILES)

    def runner(root)
      ProjectProcess::TestRunners::MinitestRunner.new(root, files: FILES)
    end

    def refusal(root)
      error = assert_raises(SharedKernel::Generic::UnsupportedError) { runner(root).load_poka_yokes }
      error.message
    end

    def outside_message(real)
      %(The test helper "test/test_helper.rb" has the real path "#{real}", which is outside the project's root. ) \
        "Only files inside the root are loaded. " \
        "Put the helper inside the root, or make its link lead to a file inside it."
    end

    def project_with_helper_linked_to(target)
      root = minitest_project("test/a_test.rb": "")
      File.symlink(target, File.join(root, HELPER))
      root
    end

    def test_a_helper_that_links_to_a_file_outside_the_root_is_refused_before_it_loads
      outside = File.join(folder, "helper.rb")
      marker = File.join(folder, "loaded")
      File.write(outside, "File.write(#{marker.dump}, \"\")\n")
      message = refusal(project_with_helper_linked_to(outside))

      assert_equal(outside_message(File.realpath(outside)), message)
      refute_path_exists(marker)
    end

    def test_a_helper_that_links_to_nothing_is_refused_by_name
      message = refusal(project_with_helper_linked_to("no_such_helper.rb"))

      assert_equal(
        %(The test helper "test/test_helper.rb" is a symbolic link that leads to nothing. ) \
          "Make the link lead to a file inside the root.",
        message
      )
    end

    def test_a_helper_that_is_a_link_that_loops_is_refused_by_name
      message = refusal(project_with_helper_linked_to("test_helper.rb"))

      assert_includes(message, %(The test helper "test/test_helper.rb" is a symbolic link that leads to nothing))
    end

    def test_a_helper_that_the_account_has_no_permission_to_read_is_refused_by_name
      root = minitest_project("test/test_helper.rb": "", "test/a_test.rb": "")
      make_unreadable(File.join(root, HELPER))

      assert_equal(
        %(The test helper "test/test_helper.rb" is a file that the account running this command has no permission ) \
          "to read. Give that account permission to read it.",
        refusal(root)
      )
    end

    def test_a_helper_that_links_to_a_file_inside_the_root_loads
      helper = "class LinkedHelperTest < Minitest::Test; def test_x = pass; end\n"
      root = minitest_project("test/real_helper.rb": helper)
      File.symlink("real_helper.rb", File.join(root, HELPER))
      ids = runner(root).load_poka_yokes.map(&:id)

      assert_includes(ids, "LinkedHelperTest#test_x")
    end

    def test_a_project_with_no_helper_loads_its_poka_yokes_without_one
      root = minitest_project("test/a_test.rb": "class NoHelperTest < Minitest::Test; def test_y = pass; end\n")

      assert_includes(runner(root).load_poka_yokes.map(&:id), "NoHelperTest#test_y")
    end
  end
end
