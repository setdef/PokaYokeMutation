# frozen_string_literal: true

require_relative("../../../test_helper")
require "minitest/mock"

# SimpleCov starts in test_helper, so it must load before the code it measures.
require_relative("../../../support/static_hits_case")

module PokaYokeMutation
  # Checks how the hit recorder tells a hit made while a file loads inside a
  # test, which is static, from a hit that the test makes.
  #
  # This class runs serially because its tests replace
  # `PokaYokeMutation::ProjectProcess::Runtime::Stack.loading?`, which every thread shares.
  class StaticHitsTest < StaticHitsCase
    def test_a_hit_at_the_top_level_of_the_file_is_static
      load_recorded(file(hit(5)))

      assert_equal([Set[5], Set.new], buckets)
    end

    def test_a_hit_in_a_class_body_or_a_block_while_the_file_loads_is_static
      load_recorded(file("Class.new { #{hit(5)} }\n[1].each { #{hit(6)} }\n"))

      assert_equal([Set[5, 6], Set.new], buckets)
    end

    def test_every_hit_of_a_static_red_rabbit_while_the_file_loads_is_static
      load_recorded(file("#{hit(5)}\n[1, 2].each { #{hit(5)} }\n"))

      assert_equal([Set[5], Set.new], buckets)
    end

    def test_a_hit_from_a_block_of_the_file_run_after_its_load_is_the_poka_yokes
      load_recorded(file("Thread.current[:pym_later] = -> { [1].each { #{hit(5)} } }\n"))
      later

      assert_equal([Set.new, Set[5]], buckets)
    end

    def test_a_hit_deep_below_the_top_level_frame_is_static
      load_recorded(file("down = ->(depth) { depth.zero? ? #{hit(5)} : down.call(depth - 1) }\ndown.call(400)\n"))

      assert_equal([Set[5], Set.new], buckets)
    end

    def test_a_hit_in_a_file_that_the_hook_compiled_is_static
      path = file(hit(5))
      recorder.load_began(path)
      RubyVM::InstructionSequence.compile(File.read(path), path, path).eval

      assert_equal([Set[5], Set.new], buckets)
    end

    def test_a_hit_in_a_file_that_bootsnap_compiled_is_static
      path = file(hit(5))
      recorder.load_began(path)
      RubyVM::InstructionSequence.compile_file(path).eval

      assert_equal([Set[5], Set.new], buckets)
    end

    def test_a_hit_in_a_file_loaded_by_a_path_that_is_not_its_real_path_is_static
      path = file(hit(5))
      folder = File.dirname(path)
      load_recorded(File.join(folder, "..", File.basename(folder), "invoice.rb"))

      assert_equal([Set[5], Set.new], buckets)
    end

    def test_a_load_of_a_path_with_no_file_is_recorded_as_given
      recorder.load_began("/app/lib/invoice.rb")

      assert_equal(Set["/app/lib/invoice.rb"], recorder.loaded)
    end

    def test_a_hit_in_a_file_whose_load_was_not_recorded_is_the_poka_yokes
      load(file(hit(5)))

      assert_equal([Set.new, Set[5]], buckets)
    end

    # The first file to load makes the recorder check the test's own hit, so
    # the hit from the second file needs a check of its own.
    def test_a_red_rabbit_the_poka_yoke_reached_first_is_static_when_a_file_reaches_it_while_loading
      load_recorded(file(""))
      recorder.record([5])
      load_recorded(file(hit(5)))

      assert_equal([Set[5], Set[5]], buckets)
    end

    def test_a_poka_yoke_that_loads_no_file_makes_no_stack_check
      ProjectProcess::Runtime::Stack.stub(:loading?, -> (_paths) { flunk("The recorder checked the stack.") }) do
        recorder.record([5])
      end

      assert_equal([Set.new, Set[5]], buckets)
    end

    # The file keeps a block when it first loads, and calls the block when it
    # loads again. Its second load isn't recorded, so the block's hit then is
    # static only if the recorder checks the stack again.
    def test_only_the_first_hit_of_a_red_rabbit_after_a_load_is_checked
      keep = "Thread.current[:pym_later] = -> { #{hit(5)} }"
      path = file("Thread.current[:pym_later] ? Thread.current[:pym_later].call : #{keep}\n")
      load_recorded(path)
      later
      load(path)

      assert_equal([Set.new, Set[5]], buckets)
    end
  end
end
