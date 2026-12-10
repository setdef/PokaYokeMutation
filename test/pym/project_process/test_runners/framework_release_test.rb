# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/project_process/test_runners/framework_release"

module PokaYokeMutation
  # Which releases of a framework each test runner takes, and what it says
  # about one it doesn't.
  class FrameworkReleaseTest < Minitest::Test
    parallelize_me!

    FrameworkRelease = ProjectProcess::TestRunners::FrameworkRelease
    private_constant(:FrameworkRelease)

    def test_every_minitest_6_release_is_taken
      %w[6.0.0 6.1.0 6.9.2].each { |found| assert_nil(FrameworkRelease.minitest.check(found), found) }
    end

    def test_minitest_5_is_refused_with_the_version_found_and_the_releases_taken
      error = assert_raises(SharedKernel::Generic::UnsupportedError) { FrameworkRelease.minitest.check("5.27.0") }

      assert_equal(
        "Your poka-yokes loaded Minitest 5.27.0, and the minitest test runner takes Minitest 6, " \
          "so pym can't run red rabbits through them. " \
          'Require a release that it takes in your Gemfile, such as gem "minitest", "~> 6.0", ' \
          'or, in a project with no Gemfile, install one with gem install minitest -v "~> 6.0".',
        error.message
      )
    end

    def test_a_release_after_minitest_6_is_refused
      assert_raises(SharedKernel::Generic::UnsupportedError) { FrameworkRelease.minitest.check("7.0.0") }
    end

    def test_every_rspec_core_3_release_from_3_13_is_taken
      %w[3.13.0 3.13.7 3.14.1].each { |found| assert_nil(FrameworkRelease.rspec.check(found), found) }
    end

    def test_rspec_core_below_3_13_is_refused_with_the_version_found_and_the_releases_taken
      error = assert_raises(SharedKernel::Generic::UnsupportedError) { FrameworkRelease.rspec.check("3.12.4") }

      assert_includes(
        error.message,
        "loaded rspec-core 3.12.4, and the rspec test runner takes rspec-core 3.13, or a later 3.x release"
      )
      assert_includes(error.message, 'gem install rspec-core -v "~> 3.13"')
    end

    def test_a_release_after_rspec_core_3_is_refused
      assert_raises(SharedKernel::Generic::UnsupportedError) { FrameworkRelease.rspec.check("4.0.0") }
    end
  end
end
