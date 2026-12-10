# frozen_string_literal: true

require_relative("../../../../test_helper")
require "fileutils"
require "pym/project_process/runtime"
require "tmpdir"

module PokaYokeMutation
  # Checks the files where forked processes write their hits: the one each
  # fork gets in the green rabbit test's process, what a forked child writes to
  # it, and what the green rabbit test's process reads back into its buckets.
  # Each test plays both processes in this one, so it runs on every system.
  class ForksParentTest < Minitest::Test
    parallelize_me!

    def setup
      @folder = Dir.mktmpdir("pym-forks-")
      @forks = ProjectProcess::Runtime::Forks::Parent.new(@folder)
    end

    def teardown
      FileUtils.remove_entry(@folder)
    end

    def running
      buckets = ProjectProcess::Runtime::Buckets.new
      buckets.start(:first)
      buckets
    end

    def drained
      yield(ProjectProcess::Runtime::Forks::Child.new(@forks.path))
      buckets = running
      @forks.drain(buckets)
      buckets
    end

    def test_each_fork_gets_a_file_of_its_own_in_the_folder
      paths = Array.new(2) { @forks.path }

      assert_equal(%w[fork-1.hits fork-2.hits].map { |name| File.join(@folder, name) }, paths)
    end

    def test_a_drain_puts_each_hit_in_the_bucket_the_child_chose_and_deletes_the_file
      buckets = drained do |child|
        child.recorded([7, 8], :poka_yoke)
        child.recorded([3], :static)
      end

      assert_equal([Set[3], { first: Set[7, 8] }, []], [buckets.static, buckets.poka_yokes, Dir.children(@folder)])
    end

    def test_a_hit_from_a_child_lands_in_the_static_bucket_when_no_poka_yoke_is_running
      ProjectProcess::Runtime::Forks::Child.new(@forks.path).recorded([7], :poka_yoke)
      buckets = ProjectProcess::Runtime::Buckets.new
      @forks.drain(buckets)

      assert_equal(Set[7], buckets.static)
    end

    def test_a_file_whose_load_began_in_a_child_is_one_loaded_during_the_poka_yoke
      path = "/app/lib/f\xFFr.rb".b
      loaded = drained { |child| child.load_began(path) }
        .loaded

      assert_equal([[path], Encoding::BINARY], [loaded.to_a, loaded.first.encoding])
    end

    # A child still running can be in the middle of a line.
    def test_a_drain_leaves_out_a_line_with_no_end
      buckets = drained { |child| File.binwrite(child.path, "poka_yoke 7\npoka_yoke 8") }

      assert_equal({ first: Set[7] }, buckets.poka_yokes)
    end

    def test_a_child_that_recorded_nothing_leaves_its_poka_yokes_bucket_as_it_was
      buckets = drained { |child| child.drain(running) }

      assert_equal({ first: Set.new }, buckets.poka_yokes)
    end

    def test_a_line_of_another_kind_is_a_fault_that_raises
      assert_raises(TypeError) { ProjectProcess::Runtime::Forks::Lines.new(running).apply(["poka_yokes 7\n"]) }
    end

    def test_a_drain_reads_each_file_once
      ProjectProcess::Runtime::Forks::Child.new(@forks.path).recorded([7], :poka_yoke)
      buckets = running
      @forks.drain(buckets)
      @forks.drain(ProjectProcess::Runtime::Buckets.new.tap { |others| others.start(:second) })

      assert_equal({ first: Set[7] }, buckets.poka_yokes)
    end

    # A child that runs on after its poka-yoke ended writes to its file again,
    # and the green rabbit test's process, which read and deleted the file at
    # its last drain, never reads that line.
    def test_a_line_a_child_writes_after_a_drain_reaches_no_later_drain
      child = ProjectProcess::Runtime::Forks::Child.new(@forks.path)
      child.recorded([7], :poka_yoke)
      @forks.drain(running)
      child.recorded([8], :poka_yoke)
      later = ProjectProcess::Runtime::Buckets.new.tap { |others| others.start(:second) }
      @forks.drain(later)

      assert_equal({ second: Set.new }, later.poka_yokes)
    end

    def test_a_child_of_a_child_writes_to_the_same_file
      buckets = drained do |child|
        ProjectProcess::Runtime::Forks::Child.new(child.path).recorded([9], :poka_yoke)
        child.recorded([7], :poka_yoke)
      end

      assert_equal({ first: Set[7, 9] }, buckets.poka_yokes)
    end

    def test_the_green_rabbit_tests_process_writes_none_of_its_own_hits_to_a_file
      assert_equal([nil, nil], [@forks.recorded([7], :poka_yoke), @forks.load_began("/app/lib/invoice.rb")])
      assert_empty(Dir.children(@folder))
    end

    def test_a_process_that_records_no_forks_gives_a_fork_the_null_device
      no_forks = ProjectProcess::Runtime::Forks::None
      results = [
        no_forks.drain(running),
        no_forks.recorded([7], :poka_yoke),
        no_forks.load_began("/app/lib/invoice.rb"),
      ]

      assert_equal([File::NULL, [nil, nil, nil]], [no_forks.path, results])
    end
  end
end
