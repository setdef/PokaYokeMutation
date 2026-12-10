# frozen_string_literal: true

require_relative("../../../support/minitest_project")

module PokaYokeMutation
  # How the Minitest adapter loads a project's tests and names them, with
  # small projects loaded into this process. Each project's classes have names
  # of their own, because every class stays defined here.
  #
  # This class runs serially because its tests load test projects into this process, where their classes and the test
  # framework's settings stay for every thread.
  class MinitestListingTest < Minitest::Test
    include MinitestProject

    PokaYoke = SharedKernel::Verification::PokaYoke
    private_constant(:PokaYoke)

    SPEC = { "test/sprocket_spec_test.rb": <<~RUBY }.freeze
      require "minitest/spec"

      describe "Sprocket" do
        it("turns") { _(1).must_equal(1) }
      end
    RUBY
    TWICE = { "test/twice_test.rb": <<~RUBY }.freeze
      require "minitest/spec"

      describe("Twice") { it("works") { pass } }
      describe("Twice") { it("works") { pass } }
    RUBY
    NAMELESS = { "test/nameless_test.rb": "Class.new(Minitest::Test) { def test_nameless = pass }\n" }.freeze
    LISTED = { "test/listed_test.rb": "class ListedTest < Minitest::Test; def test_listed = pass; end\n" }.freeze
    WHERE = { "test/where_test.rb": "class WhereTest < Minitest::Test; def test_here = pass; end\n" }.freeze
    SOURCELESS = { "test/sourceless_test.rb": <<~RUBY }.freeze
      class SourcelessTest < Minitest::Test
        define_method(:test_hash, Kernel.instance_method(:hash))
      end
    RUBY
    HELPED = {
      "test/test_helper.rb": "(module ::PokaYokeMutation; Testing::SampleRuns; end).ran(:helper)\n",
      "test/a_test.rb": <<~RUBY,
        (module ::PokaYokeMutation; Testing::SampleRuns; end).ran(:a)

        class HelperFirstTest < Minitest::Test
          def test_a = pass
        end
      RUBY
      "test/b_test.rb": <<~RUBY,
        require "test_helper"
        require_relative "test_helper"
        (module ::PokaYokeMutation; Testing::SampleRuns; end).ran(:b)
      RUBY
    }.freeze
    ELSEWHERE = {
      "spec/unit/thing_check.rb": <<~RUBY,
        require "thing_support"

        class ThingCheckTest < Minitest::Test
          def test_t = pass
        end
      RUBY
      "support/thing_support.rb": "THING_SUPPORT = true\n",
    }.freeze
    BASE = { "test/base_test.rb": <<~RUBY }.freeze
      Class.new(Minitest::Test)

      class AfterTheNamelessBaseTest < Minitest::Test
        def test_after = pass
      end
    RUBY
    LAZY = { "test/lazy_test.rb": "class LazyLoadTest < Minitest::Test; def test_l = pass; end\n" }.freeze
    private_constant(:BASE, :ELSEWHERE, :HELPED, :LAZY, :LISTED, :NAMELESS, :SOURCELESS, :SPEC, :TWICE, :WHERE)

    def test_a_spec_poka_yoke_has_its_describe_block_and_its_method_in_its_id
      runner = loaded(SPEC)

      refute_nil(listed(runner, "Sprocket#test_0001_turns"))
      assert_equal("passed", run_ids(runner, "Sprocket#test_0001_turns").first.status)
    end

    def test_two_poka_yokes_with_the_same_id_raise_naming_the_id
      error = assert_raises(SharedKernel::Generic::UnsupportedError) { loaded(TWICE) }

      assert_includes(error.message, '"Twice#test_0001_works"')
    end

    def test_a_test_class_with_no_name_raises_naming_its_poka_yokes
      error = assert_raises(SharedKernel::Generic::UnsupportedError) { loaded(NAMELESS) }

      assert_includes(error.message, "test_nameless")
    end

    def test_a_test_class_with_no_name_and_no_poka_yokes_is_left_out_without_raising
      runner = loaded(BASE)

      refute_nil(listed(runner, "AfterTheNamelessBaseTest#test_after"))
    end

    def test_load_poka_yokes_takes_the_classes_out_of_minitests_list
      loaded(LISTED)

      refute_includes(Minitest::Runnable.runnables, ListedTest)
    end

    def test_each_poka_yoke_names_its_file_from_the_projects_root_and_has_no_location
      expected = PokaYoke.new(id: "WhereTest#test_here", name: "test_here", file: "test/where_test.rb", location: nil)

      assert_equal(expected, listed(loaded(WHERE), "WhereTest#test_here"))
    end

    def test_a_poka_yoke_method_that_ruby_gives_no_source_for_has_no_file
      assert_nil(listed(loaded(SOURCELESS), "SourcelessTest#test_hash").file)
    end

    def test_the_helper_loads_before_the_test_files_and_once
      Testing::SampleRuns.take
      runner = loaded(HELPED)

      refute_nil(listed(runner, "HelperFirstTest#test_a"))
      assert_equal(%i[helper a b], Testing::SampleRuns.take)
    end

    def test_files_and_libs_choose_what_loads_from_where
      runner = loaded(ELSEWHERE, files: ["spec/**/*_check.rb"], libs: ["support"])

      refute_nil(listed(runner, "ThingCheckTest#test_t"))
    end

    def test_run_loads_the_poka_yokes_when_load_poka_yokes_never_did
      runner = ProjectProcess::TestRunners::MinitestRunner.new(minitest_project(LAZY))

      assert_equal(%w[passed], run_ids(runner, "LazyLoadTest#test_l").map(&:status))
    end
  end
end
