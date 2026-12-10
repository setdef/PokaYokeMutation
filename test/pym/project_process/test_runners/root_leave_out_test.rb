# frozen_string_literal: true

require_relative("../../../test_helper")
require "fileutils"
require "pym/project_process/test_runners/root"
require "tmpdir"

module PokaYokeMutation
  # Checks that a test pattern that starts with ! leaves out the files that the
  # patterns before it matched, as a scope pattern does, so that the files of
  # fixture projects under test/ don't load into the green rabbit test.
  class RootLeaveOutTest < Minitest::Test
    parallelize_me!

    Root = ProjectProcess::TestRunners::Root
    private_constant(:Root)

    def setup
      @root = Dir.mktmpdir("pym-root-leave-out-")
      %w[test/cart_test.rb test/fixtures/shop/greeter_test.rb test/support/helper_test.rb].each { |name| write(name) }
    end

    def teardown
      FileUtils.remove_entry(@root)
    end

    def write(name)
      path = File.join(@root, name)
      FileUtils.mkdir_p(File.dirname(path))
      File.write(path, "")
    end

    def files(*patterns)
      Root.new(@root).files(patterns).map { |path| Root.new(@root).relative(path) }
    end

    def test_a_pattern_that_starts_with_a_bang_leaves_out_what_the_patterns_before_it_matched
      assert_equal(%w[test/cart_test.rb test/support/helper_test.rb], files("test/**/*_test.rb", "!test/fixtures/**/*"))
    end

    def test_a_file_left_out_comes_back_when_a_later_pattern_matches_it
      assert_equal(
        %w[test/cart_test.rb test/fixtures/shop/greeter_test.rb],
        files("test/**/*_test.rb", "!test/fixtures/**/*", "test/fixtures/shop/*_test.rb", "!test/support/**/*")
      )
    end

    def test_a_pattern_that_starts_with_a_bang_alone_selects_nothing
      assert_empty(files("!test/fixtures/**/*"))
    end
  end
end
