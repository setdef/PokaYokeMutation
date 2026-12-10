# frozen_string_literal: true

require_relative("../../../../test_helper")
require "pym/project_process/runtime"

module PokaYokeMutation
  # Checks how the loader tells its hook from another module that defines
  # load_iseq, and which module Ruby calls first, on stand-ins for
  # RubyVM::InstructionSequence, so this process loads its files as usual.
  class HookTest < Minitest::Test
    parallelize_me!

    # A module that defines load_iseq, as Bootsnap's does.
    def rival
      Module.new do
        def load_iseq(_path)
          :rival
        end
      end
    end

    def test_a_copy_is_a_new_module_each_time
      copies = [ProjectProcess::Runtime::Loader::Hook.copy, ProjectProcess::Runtime::Loader::Hook.copy]

      assert_equal(3, [ProjectProcess::Runtime::Loader::Hook, *copies].uniq.size)
    end

    def test_a_copy_is_known_as_the_hook
      assert(ProjectProcess::Runtime::Loader::Hook.copy?(ProjectProcess::Runtime::Loader::Hook.copy))
    end

    def test_another_module_with_a_load_iseq_is_not_the_hook
      refute(ProjectProcess::Runtime::Loader::Hook.copy?(rival))
    end

    def test_a_module_with_a_load_iseq_is_a_rival
      assert(ProjectProcess::Runtime::Loader::Hook.rival?(rival))
    end

    def test_a_module_with_a_private_load_iseq_is_a_rival
      hidden = rival
      hidden.__send__(:private, :load_iseq)

      assert(ProjectProcess::Runtime::Loader::Hook.rival?(hidden))
    end

    def test_a_module_that_includes_a_load_iseq_is_a_rival
      assert(ProjectProcess::Runtime::Loader::Hook.rival?(Module.new.include(rival)))
    end

    def test_a_module_with_no_load_iseq_is_not_a_rival
      refute(ProjectProcess::Runtime::Loader::Hook.rival?(Module.new))
    end

    def test_a_copy_of_the_hook_is_not_a_rival
      refute(ProjectProcess::Runtime::Loader::Hook.rival?(ProjectProcess::Runtime::Loader::Hook.copy))
    end

    def test_nothing_is_ahead_when_the_hook_is_in_front
      iseq_class = Class.new
      iseq_class.singleton_class.prepend(rival)
      iseq_class.singleton_class.prepend(ProjectProcess::Runtime::Loader::Hook.copy)

      assert_nil(ProjectProcess::Runtime::Loader::Hook.ahead(iseq_class))
    end

    def test_a_rival_in_front_of_the_hook_is_ahead
      iseq_class = Class.new
      front = rival
      iseq_class.singleton_class.prepend(ProjectProcess::Runtime::Loader::Hook.copy)
      iseq_class.singleton_class.prepend(front)

      assert_same(front, ProjectProcess::Runtime::Loader::Hook.ahead(iseq_class))
    end

    def test_the_first_of_two_modules_ahead_of_the_hook_is_the_one_that_is_ahead
      iseq_class = Class.new
      behind = rival
      front = rival
      iseq_class.singleton_class.prepend(ProjectProcess::Runtime::Loader::Hook.copy)
      iseq_class.singleton_class.prepend(behind)
      iseq_class.singleton_class.prepend(front)

      assert_same(front, ProjectProcess::Runtime::Loader::Hook.ahead(iseq_class))
    end

    def test_the_module_ahead_is_the_one_that_defines_load_iseq_not_one_that_includes_it
      iseq_class = Class.new
      front = rival
      iseq_class.singleton_class.prepend(ProjectProcess::Runtime::Loader::Hook.copy)
      iseq_class.singleton_class.prepend(Module.new.include(front))

      assert_same(front, ProjectProcess::Runtime::Loader::Hook.ahead(iseq_class))
    end

    def test_nothing_is_ahead_when_no_module_defines_load_iseq
      assert_nil(ProjectProcess::Runtime::Loader::Hook.ahead(Class.new))
    end

    def test_a_load_iseq_of_the_class_itself_is_ahead_when_no_hook_is_installed
      iseq_class = Class.new
      iseq_class.define_singleton_method(:load_iseq) { |_path| nil }

      assert_same(iseq_class.singleton_class, ProjectProcess::Runtime::Loader::Hook.ahead(iseq_class))
    end
  end
end
