# frozen_string_literal: true

require_relative("../../../../support/runtime_stand_ins")
require "pym/shared_kernel/generic/processes/parent_only"

module PokaYokeMutation
  # How the parent that forks keeps its pipe for results from every other
  # process, with a stand-in for Process whose _fork returns what a fork
  # returns on the side the test chooses, so the tests run in this process on
  # every system. A pipe's read end reaches its end only once no process
  # holds the write end.
  class ParentOnlyTest < Minitest::Test
    parallelize_me!

    include RuntimeStandIns

    # The write end as the fork parent has it: an IO made from the
    # descriptor's number, with autoclose off, whose original IO is gone, and
    # without close-on-exec, as spawn hands it over.
    def pipe_from_a_descriptor_number
      reader, writer = IO.pipe
      writer.autoclose = false
      writer.close_on_exec = false
      [reader, IO.for_fd(writer.fileno, "w", autoclose: false)]
    end

    # `close` alone leaves the writer's descriptor open while autoclose is off.
    def close(reader, writer = nil)
      reader&.close
      return unless writer && !writer.closed?

      writer.autoclose = true
      writer.close
    end

    def forked(pid, times: 1)
      reader, writer = pipe_from_a_descriptor_number
      process = Forks.new(pid)
      SharedKernel::Generic::Processes::ParentOnly.keep(writer, process)
      [reader, writer, Array.new(times) { process._fork }]
    end

    def test_the_pipe_is_kept_from_every_program_that_a_process_runs
      reader, writer = forked(4242)

      assert_predicate(writer, :close_on_exec?)
    ensure
      close(reader, writer)
    end

    def test_a_forked_child_closes_the_pipe_for_good
      reader, _writer, pids = forked(0)

      assert_equal([[0], nil], [pids, reader.read_nonblock(1, exception: false)])
    ensure
      close(reader)
    end

    def test_a_child_of_a_child_finds_the_pipe_closed_already
      reader, _writer, pids = forked(0, times: 2)

      assert_equal([[0, 0], nil], [pids, reader.read_nonblock(1, exception: false)])
    ensure
      close(reader)
    end

    def test_the_parent_keeps_the_pipe_open_after_it_forks
      reader, writer, pids = forked(4242)

      assert_equal([[4242], :wait_readable], [pids, reader.read_nonblock(1, exception: false)])
    ensure
      close(reader, writer)
    end
  end
end
