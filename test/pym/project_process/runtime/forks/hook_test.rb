# frozen_string_literal: true

require_relative("../../../../support/runtime_stand_ins")
require "fileutils"
require "pym/project_process/runtime"
require "tmpdir"

module PokaYokeMutation
  # Checks the hook on Process._fork that gives each forked child a file for
  # its hits, with a stand-in for Process whose _fork returns what a fork
  # returns on the side the test chooses, so the tests run in this process on
  # every system.
  class ForksHookTest < Minitest::Test
    parallelize_me!

    include RuntimeStandIns

    def setup
      @folder = Dir.mktmpdir("pym-forks-")
      @recorder = ProjectProcess::Runtime::Recorder.new
    end

    def teardown
      FileUtils.remove_entry(@folder)
    end

    def forked(pid)
      process = Forks.new(pid)
      ProjectProcess::Runtime.record_forks(@folder, @recorder, process)
      @recorder.poka_yoke_started(:first)
      process._fork
    end

    def fork_file
      File.join(@folder, "fork-1.hits")
    end

    def test_a_forked_child_writes_each_hit_to_its_file
      forked(0)
      @recorder.record([7])
      @recorder.load_began("/app/lib/invoice.rb")

      assert_equal("poka_yoke 7\nload L2FwcC9saWIvaW52b2ljZS5yYg== UTF-8\n", File.binread(fork_file))
    end

    def test_the_forking_process_reads_its_childs_file_when_the_poka_yoke_finishes
      assert_equal(4242, forked(4242))
      File.binwrite(fork_file, "poka_yoke 9\n")
      @recorder.record([7])
      @recorder.poka_yoke_finished(:passed)

      assert_equal([{ first: Set[7, 9] }, []], [@recorder.poka_yokes, Dir.children(@folder)])
    end
  end
end
