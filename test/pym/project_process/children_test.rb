# frozen_string_literal: true

require_relative("../../fixtures/lean_ruby")
require_relative("../../support/runtime_process")

# What the fork parent does before it forks a child, in a Ruby process of its
# own, because a hit that a Ractor made lands in that process's recorder. The
# forking is a stand-in that starts a process that ends at once, so the
# program runs on every system.
class ChildrenTest < Minitest::Test
  include RuntimeProcess

  parallelize_me!

  # Makes a hit in a Ractor while the parent loads, and starts a child.
  START = <<~RUBY.freeze
    require "pym/shared_kernel/generic/processes/child_process"
    require "pym/project_process/children"
    require "pym/project_process/workers"
    require "pym/shared_kernel/generic/processes/output_pipe"
    module PokaYokeMutation
      forking = Object.new
      def forking.start(_work)
        child = SharedKernel::Generic::Processes::ChildProcess.started({}) { |group| Process.spawn(*#{LeanRuby::COMMAND.inspect}, "-e", "nil", **group.spawn_options) }
        [child, IO.pipe.first, SharedKernel::Generic::Processes::OutputPipe.new(IO.pipe.first)]
      end
      relay = Object.new
      Ractor.new { PokaYokeMutation::Active.hit(1) }.value
      children = ProjectProcess::Children.new(ProjectProcess::Workers.new(forking, 1) { nil }, relay)
      children.start(Struct.new(:timeout_ms).new(30_000), nil)
      children.stop
      p ProjectProcess::Runtime::RECORDER.static.to_a
    end
  RUBY
  private_constant(:START)

  # Starts children whose works note the slot that each child's environment
  # holds as its work starts. The stand-in for the forking does the work
  # itself, in this program, and starts a process that runs the run's script
  # in the child's place. The first child ends at once, and the third starts
  # once the parent has seen the first end.
  SLOTS = <<~RUBY.freeze
    require "pym/shared_kernel/generic/processes/child_process"
    require "pym/project_process/children"
    require "pym/project_process/workers"
    require "pym/shared_kernel/generic/processes/output_pipe"
    module PokaYokeMutation
      Run = Struct.new(:script, :timeout_ms)
      seen = []
      ended = []
      forking = Object.new
      forking.define_singleton_method(:start) do |work|
        script = work.call(nil)
        child = SharedKernel::Generic::Processes::ChildProcess.started({}) { |group| Process.spawn(*#{LeanRuby::COMMAND.inspect}, "-e", script, **group.spawn_options) }
        reader, writer = IO.pipe
        writer.close
        errors, written = IO.pipe
        written.close
        [child, reader, SharedKernel::Generic::Processes::OutputPipe.new(errors)]
      end
      relay = Object.new
      relay.define_singleton_method(:exited) { |run, _ending| ended << run.script }
      children = ProjectProcess::Children.new(ProjectProcess::Workers.new(forking, 1) { nil }, relay)
      work = -> (script) { Object.new.tap { |it| it.define_singleton_method(:call) { |_| seen << ENV.fetch("PYM_WORKER"); script } } }
      children.start(Run.new("nil", 30_000), work.call("nil"))
      children.start(Run.new("sleep", 30_000), work.call("sleep"))
      commands, = IO.pipe
      children.wait(commands) until ended.include?("nil")
      children.start(Run.new("sleep 1", 30_000), work.call("sleep"))
      children.stop
      print(seen.join(" "))
    end
  RUBY
  private_constant(:SLOTS)

  # The child inherits the static bucket, so the hits that the project's
  # Ractors made while the parent loaded are in it before the fork.
  def test_the_hits_of_the_projects_ractors_are_in_the_static_bucket_before_a_child_starts
    assert_equal("[1]\n", run_program(START).first)
  end

  # Each child holds the lowest slot that no running child holds, in its
  # environment before its work starts, so the slot of a child that ended
  # goes to the next child.
  def test_each_child_holds_the_lowest_slot_that_no_running_child_holds
    assert_equal("0 1 0", run_program(SLOTS).first)
  end
end
