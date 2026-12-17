# frozen_string_literal: true

require_relative("../../../test_helper")
require "minitest/mock"
require "pym/orchestrator/isolation/release_pipe"

module PokaYokeMutation
  # The pipe on which the orchestrator releases the run of a process started
  # ahead: the process gets its read end, and the orchestrator writes one line
  # on the other, once, however the process fared.
  #
  # This class runs serially because its tests replace `IO.pipe`, which every thread shares.
  class ReleasePipeTest < Minitest::Test
    def test_the_process_gets_the_read_end_which_closes_here_once_the_process_holds_it
      given = nil
      result, release = Orchestrator::Isolation::ReleasePipe.opened { |reader| given = reader }
      release.close

      assert_equal([true, true], [result.equal?(given), given.closed?])
    end

    def test_a_start_that_raises_closes_both_ends
      pipe = IO.pipe

      IO.stub(:pipe, pipe) do
        assert_raises(Errno::ENOENT) { Orchestrator::Isolation::ReleasePipe.opened { raise(Errno::ENOENT) } }
      end

      assert_equal([true, true], pipe.map(&:closed?))
    end

    def test_a_release_writes_one_line_and_ends_the_pipe
      reader, writer = IO.pipe
      Orchestrator::Isolation::ReleasePipe.new(writer).release

      assert_equal(["\n", true], [reader.read, writer.closed?])
    ensure
      reader&.close
    end

    def test_a_start_writes_one_line_and_leaves_the_pipe_open_for_the_release
      reader, writer = IO.pipe
      pipe = Orchestrator::Isolation::ReleasePipe.new(writer)
      pipe.start
      open = !writer.closed?
      pipe.release

      assert_equal(["\n\n", true], [reader.read, open])
    ensure
      reader&.close
    end

    def test_a_release_to_a_process_that_ended_raises_nothing_and_still_closes_the_pipe
      reader, writer = IO.pipe
      reader.close
      release = Orchestrator::Isolation::ReleasePipe.new(writer)

      assert_equal([nil, true], [release.release, writer.closed?])
    end
  end
end
