# frozen_string_literal: true

require_relative("../../../test_helper")

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative("../../../support/loader_stand_in")

module PokaYokeMutation
  # Checks how the loading check gives an instrumented file that had loaded
  # before the loader installed its hook, as Bundler loads a file that a
  # gemspec requires while it sets up the bundle, on a stand-in for
  # RubyVM::InstructionSequence. The check doesn't stop the green rabbit test
  # for such a file: the plan gives its red rabbits the status Ignored.
  #
  # This class runs serially because its tests add paths to $LOADED_FEATURES, which every thread shares.
  class PreloadedCheckTest < Minitest::Test
    include LoaderStandIn

    RECEIPT = "/app/lib/receipt.rb"
    private_constant(:RECEIPT)

    # Installs the loader while Ruby lists +path+ as loaded, and then no longer.
    def install_after(path, paths = [INSTRUMENTED], separator = nil)
      $LOADED_FEATURES.push(path)
      install(paths, separator)
    ensure
      $LOADED_FEATURES.delete(path)
    end

    def test_the_check_gives_the_path_of_an_instrumented_file_that_loaded_before_the_hook
      install_after(INSTRUMENTED)

      assert_equal([INSTRUMENTED], ProjectProcess::Runtime::Loader.check([INSTRUMENTED], iseq_class))
    end

    def test_the_check_gives_the_path_that_the_cache_lists_for_a_file_that_ruby_lists_under_another
      real, other = two_spellings
      install_after(real, [other])

      assert_equal([other], ProjectProcess::Runtime::Loader.check([real], iseq_class))
    end

    def test_the_check_gives_the_path_that_the_cache_lists_when_it_lists_the_real_path
      real, other = two_spellings
      install_after(other, [real])

      assert_equal([real], ProjectProcess::Runtime::Loader.check([other], iseq_class))
    end

    def test_the_check_gives_the_path_that_the_cache_lists_on_windows_whatever_the_spelling
      install_after("c:\\app\\LIB\\receipt.rb", ["C:/App/lib/Invoice.rb", "C:/App/lib/Receipt.rb"], WINDOWS)

      assert_equal(
        ["C:/App/lib/Receipt.rb"],
        ProjectProcess::Runtime::Loader.check(["c:\\app\\LIB\\receipt.rb"], iseq_class)
      )
    end

    def test_the_check_gives_the_path_of_the_file_among_the_others_that_the_cache_lists
      install_after(RECEIPT, [INSTRUMENTED, RECEIPT])

      assert_equal([RECEIPT], ProjectProcess::Runtime::Loader.check([RECEIPT], iseq_class))
    end

    def test_the_check_gives_none_for_an_instrumented_file_that_the_hook_served_after_the_file_loaded_before_it
      install_after(INSTRUMENTED)
      iseq_class.load_iseq(INSTRUMENTED)

      assert_empty(ProjectProcess::Runtime::Loader.check([INSTRUMENTED], iseq_class))
    end

    def test_a_file_that_loaded_before_the_hook_is_no_part_of_the_error_for_a_file_that_the_hook_missed
      install_after(INSTRUMENTED, [INSTRUMENTED, RECEIPT])
      error = refusal([INSTRUMENTED, RECEIPT])

      assert_equal([[RECEIPT], false], [error.files, error.message.include?(INSTRUMENTED)])
    end

    def test_a_second_install_counts_what_had_loaded_by_then
      install
      install_after(INSTRUMENTED)

      assert_equal([INSTRUMENTED], ProjectProcess::Runtime::Loader.check([INSTRUMENTED], iseq_class))
    end

    def test_a_file_that_no_poka_yoke_and_no_setup_loaded_is_no_file_that_loaded_before_the_hook
      install

      assert_empty(ProjectProcess::Runtime::Loader.check([], iseq_class))
    end
  end
end
