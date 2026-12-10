# frozen_string_literal: true

require_relative("../../../support/isolation_stand_ins")
require "json"
require "pym/orchestrator/isolation"
require "pym/shared_kernel/generic/processes/pulse"
require "tmpdir"

module PokaYokeMutation
  # What passes between the orchestrator and the parent that forks, through
  # the pipe that carries the parent's runs and the pipe that carries its
  # lines. The test holds the parent's ends of both pipes, so it takes runs and
  # writes lines as the parent would, on every system, with a stand-in for
  # Process in place of the parent's process.
  class ParentProcessExchangeTest < Minitest::Test
    include IsolationStandIns

    parallelize_me!

    # A line that the parent writes about a run.
    LINE = "#{JSON.generate({ red_rabbit: 7, message: { ended: true } })}\n".freeze
    # The most that one read of the parent's pipe takes.
    PIPE = 65_536
    # What a read of the pipe of the parent's runs takes off it to leave room.
    ROOM = 4_096
    # Test IDs for a run whose line is many times longer than ROOM.
    LONG_IDS = Array.new(1_000) { |n| format("SampleTest#test_value_%04d_of_a_long_run_line", n) }
      .freeze
    private_constant(:LINE, :PIPE, :ROOM, :LONG_IDS)

    def setup
      super
      @taken, @commands = IO.pipe
      results, @output = IO.pipe
      child = fake_child
      pipes = Orchestrator::Isolation::ParentPipes.new(commands: @commands, results:)
      @parent = Orchestrator::Isolation::ParentProcess.new(child, pipes, Dir.mktmpdir("pym-fork-"))
    end

    def teardown
      # The parent's ends first, so that the stop finds the pipe of its lines
      # ended and needs none of the parent's grace.
      [@taken, @output].each(&:close)
      @parent.stop
      super
    end

    # What the parent has taken from the pipe of its runs so far.
    def taken
      bytes = +""
      loop do
        chunk = @taken.read_nonblock(PIPE, exception: false)
        return bytes unless chunk.is_a?(String)

        bytes << chunk
      end
    end

    # Writes into the pipe of the parent's runs until it takes no more, and
    # gives the bytes that it took.
    def fill_pipe_of_runs
      filled = 0
      loop do
        written = @commands.write_nonblock("x" * ROOM, exception: false)
        return filled if written == :wait_writable

        filled += written
      end
    end

    def test_a_line_from_the_parent_arrives_while_the_pipe_of_its_runs_is_full
      # The parent has taken nothing of what fills the pipe of its runs, and
      # wrote a line before it stopped reading.
      fill_pipe_of_runs
      @output.write(LINE)
      @parent.give(sample_run)

      assert_equal(JSON.parse(LINE), @parent.receive)
    end

    # Sends the parent's line after each step of the run line, until the pipe
    # of its runs has carried all of +whole+, of which +sent+ has gone through.
    # Gives the lines that arrived and the bytes that went through.
    def pass_on(whole, sent = +"")
      sent << taken
      received = []
      while sent.bytesize < whole.bytesize
        @output.write(LINE)
        received << @parent.receive
        sent << taken
      end
      [received.uniq, sent]
    end

    def test_a_pulse_that_is_due_beats_in_the_wait_for_a_line
      beats = 0
      now = 0.0
      pulse = SharedKernel::Generic::Processes::Pulse.new(1, clock: -> { now += 1.0 }) { beats += 1 }
      @output.write(LINE)
      @parent.receive(pulse)

      assert_equal(1, beats)
    end

    def test_a_pulse_that_is_not_due_does_not_beat
      beats = 0
      pulse = SharedKernel::Generic::Processes::Pulse.new(60, clock: -> { 0.0 }) { beats += 1 }
      @output.write(LINE)
      @parent.receive(pulse)

      assert_equal(0, beats)
    end

    def test_a_run_line_longer_than_the_room_in_the_pipe_of_its_runs_goes_on_as_the_parent_takes_it
      # The pipe is full until the test takes ROOM bytes off it, so it has room
      # for a part of the run line, whatever the pipe holds. Each line that the
      # parent writes makes pym write on, so the line goes on in as many steps
      # as the room needs.
      filler = "x" * fill_pipe_of_runs
      run = sample_run(poka_yoke_ids: LONG_IDS)
      @parent.give(run)
      whole = "#{filler}#{run.to_json}\n"

      assert_equal([[JSON.parse(LINE)], whole], pass_on(whole, @taken.readpartial(ROOM)))
    end

    def test_a_parent_that_ends_before_it_takes_the_rest_of_a_run_line_raises_an_error_that_says_so
      # A full pipe leaves the run line unwritten whatever a pipe holds.
      fill_pipe_of_runs
      @parent.give(sample_run)
      @taken.close
      error = assert_raises(SharedKernel::Protocol::RunMessages::Error) { @parent.receive }

      assert_equal("The fork parent ended before it read what pym gave it to fork.", error.message)
    end

    def test_a_line_that_the_end_of_the_pipe_cuts_off_never_arrives
      @output.write(LINE, LINE.byteslice(0, 10))
      @output.close

      assert_equal([JSON.parse(LINE), nil], [@parent.receive, @parent.receive])
    end
  end
end
