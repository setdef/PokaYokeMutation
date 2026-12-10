# frozen_string_literal: true

require_relative("../../../test_helper")

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative("../../../support/loader_stand_in")

module PokaYokeMutation
  # Checks what the loader's hook serves, and how its override of prepend keeps
  # it in front, on a stand-in for RubyVM::InstructionSequence.
  # loader/check_test.rb checks the loading check, and loader_process_test.rb
  # installs the loader on the real class.
  #
  # This class runs serially because its tests capture standard output and standard error, which every thread shares.
  class LoaderTest < Minitest::Test
    include LoaderStandIn

    def test_an_instrumented_file_gets_its_instrumented_source
      install

      assert_equal("instrumented", loaded(INSTRUMENTED))
    end

    def test_the_instrumented_source_is_compiled_under_the_files_path
      install
      iseq = iseq_class.load_iseq(INSTRUMENTED)

      assert_equal([INSTRUMENTED, INSTRUMENTED], [iseq.path, iseq.absolute_path])
    end

    # Ruby shows a file's real path as its absolute path, and as __dir__, when
    # it loads the file without the loader.
    def test_the_instrumented_source_is_compiled_with_the_files_real_path_as_its_absolute_path
      real, other = two_spellings
      install([other])
      iseq = iseq_class.load_iseq(other)

      assert_equal([other, real], [iseq.path, iseq.absolute_path])
    end

    # Ruby warns when a constant is set a second time, and a project process
    # that installs the loader again would print it on the project's standard
    # error.
    def test_installing_a_cache_again_prints_no_warning
      install
      _, warnings = capture_io { install }

      assert_empty(warnings)
    end

    # A hook with no cache behind it would serve nothing, and no check would
    # say so, so a cache that can't be read leaves the class as it was.
    def test_a_cache_that_cannot_be_read_installs_no_hook
      before = iseq_class.singleton_class.ancestors

      assert_raises(SystemCallError) { ProjectProcess::Runtime::Loader.install(File.join(folder, "none"), iseq_class) }
      assert_equal(before, iseq_class.singleton_class.ancestors)
    end

    def test_a_file_that_is_not_instrumented_is_left_to_ruby
      install

      assert_nil(iseq_class.load_iseq("/app/lib/receipt.rb"))
    end

    def test_a_file_that_is_not_instrumented_goes_to_a_load_iseq_installed_before
      iseq_class.singleton_class.prepend(rival)
      install

      assert_equal(%w[instrumented rival], [loaded(INSTRUMENTED), loaded("/app/lib/receipt.rb")])
    end

    def test_a_load_iseq_prepended_later_gets_a_copy_of_the_hook_in_front
      install
      iseq_class.singleton_class.prepend(rival)

      assert(ProjectProcess::Runtime::Loader::Hook.copy?(iseq_class.singleton_class.ancestors.first))
      assert_equal(%w[instrumented rival], [loaded(INSTRUMENTED), loaded("/app/lib/receipt.rb")])
    end

    def test_a_module_prepended_twice_gets_two_copies_in_front
      install
      front = rival
      2.times { iseq_class.singleton_class.prepend(front) }
      copies = iseq_class.singleton_class.ancestors.take_while { |mod| !mod.equal?(front) }

      assert_equal([true, true], copies.map { |mod| ProjectProcess::Runtime::Loader::Hook.copy?(mod) })
    end

    def test_one_prepend_of_a_module_with_load_iseq_and_one_without_gets_a_copy_in_front
      install
      iseq_class.singleton_class.prepend(Module.new, rival)

      assert_equal(%w[instrumented rival], [loaded(INSTRUMENTED), loaded("/app/lib/receipt.rb")])
    end

    def test_a_module_with_no_load_iseq_gets_no_copy
      install
      before = iseq_class.singleton_class.ancestors.size
      iseq_class.singleton_class.prepend(Module.new)

      assert_equal(before + 1, iseq_class.singleton_class.ancestors.size)
    end

    def test_prepend_returns_the_singleton_class
      install

      assert_same(iseq_class.singleton_class, iseq_class.singleton_class.prepend(rival))
    end

    def test_an_instrumented_file_is_served_by_its_real_path
      real, other = two_spellings
      install([other])

      assert_equal("instrumented", loaded(real))
    end

    def test_a_path_on_windows_is_served_by_another_spelling
      install(["C:/App/lib/Invoice.rb"], WINDOWS)

      assert_equal("instrumented", loaded("c:\\app\\LIB\\invoice.rb"))
    end

    def test_the_loaded_files_are_a_copy_of_the_list_as_it_stands
      features = ["/app/test/test_helper.rb"]
      loaded = ProjectProcess::Runtime::Loader.loaded(features)
      features << "/app/lib/late.rb"

      assert_equal(["/app/test/test_helper.rb"], loaded)
    end
  end
end
