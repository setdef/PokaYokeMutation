# frozen_string_literal: true

# The text that a program starts with where the system has no fork, which
# gives the program a `fork` whose child is a process of its own. `rake test`
# doesn't load it: `RuntimeProcess` reads it as text.
#
# The child runs the same program again from its start, in a new process, and
# takes the child's side of its Nth call of `fork`, as the call that made it
# says (REPLAY_FORK_TODO holds the number of calls to pass at each fork that
# led to the child, so a child's child replays both). A program that is the
# same each time it runs, as the tests' programs are, reaches that call in the
# state that a real fork's child inherits, except for two things that the
# child makes true at the call, as a real fork does:
#
# - The collector that the parent started is dead: a fork copies no thread,
#   and a Ractor's thread is a thread, so a call that asks the collector for
#   anything raises, where in a real child it would wait for good.
# - The green rabbit test that the parent readied belongs to another process,
#   so the child may ready its own.
#
# The program must give the same results at each run: it takes any folder it
# works in from the environment, never from a name made at random.
require "rbconfig"

module PokaYokeMutation
  class ::ReplayFork
    DEAD = "The collector that the parent started has no thread in a forked child."
    private_constant(:DEAD)

    def initialize(todo, source)
      @todo = todo.to_s.split(",").map { |number| Integer(number, 10) }
      @source = source
      @taken = []
      @calls = 0
    end

    def call
      @calls += 1
      return child if @todo.first == @calls

      raise(ArgumentError, "A replay can't pass a fork that its original's parent made.") unless @todo.empty?

      environment = { REPLAY_FORK_TODO: [*@taken, @calls].join(",") }.transform_keys(&:to_s)
      Process.spawn(environment, RbConfig.ruby, *includes, "-e", @source)
    end

    private def child
      @taken << @todo.shift
      @calls = 0
      die_with_the_parents_collector
      0
    end

    private def includes
      $LOAD_PATH.flat_map { |path| ["-I", path] }
    end

    private def die_with_the_parents_collector
      return unless defined?(ProjectProcess::Runtime::PROCESS_COLLECTOR)

      collector = ProjectProcess::Runtime::PROCESS_COLLECTOR
      held = collector.instance_variable_get(:@collector)
      collector.instance_variable_set(:@green_rabbit_test, nil)
      %i[drain unstarted].each { |name| held.define_singleton_method(name) { |*| raise(DEAD) } } if held
    end
  end

  REPLAY_FORK = ReplayFork.new(ENV.fetch("REPLAY_FORK_TODO", nil), ENV.fetch("REPLAY_FORK_SOURCE"))

  Process.define_singleton_method(:_fork) { REPLAY_FORK.call }
  Process.define_singleton_method(:fork) do |&block|
    pid = Process._fork
    return pid unless pid.zero? && block

    block.call
    exit
  end
  module ::Kernel
    private def fork(&)
      Process.fork(&)
    end
  end

  private_constant(:REPLAY_FORK)
end
