# frozen_string_literal: true

require_relative "../shared_kernel/generic/processes/line_reader"
require_relative "../shared_kernel/generic/processes/parent_only"
require_relative "../shared_kernel/generic/processes/recorded_groups"
require_relative "children"
require_relative "finisher"
require_relative "forked_streams"
require_relative "forked_works"
require_relative "forking"
require_relative "loaded_poka_yokes"
require_relative "orders"
require_relative "relay"

module PokaYokeMutation
  module ProjectProcess
    class ForkParent
      def self.build(runner, details, process = Process)
        descriptor, folder = details
        path = folder.to_s
        relay = Relay.new(taken(descriptor.to_s, process))
        forking = Forking.new(
          ForkedStreams,
          recorded: SharedKernel::Generic::Processes::RecordedGroups.new(File.join(path, "groups"))
        )
        new(runner, Children.new(forking, relay), relay, path)
      end

      def initialize(runner, children, relay, folder)
        @runner = runner
        @children = children
        @relay = relay
        @folder = folder
      end

      def call(input = $stdin, finisher = Finisher.new)
        finisher.call(@relay) { serve(input) }
      end

      def self.taken(descriptor, process)
        io = IO.for_fd(Integer(descriptor, 10), "w", autoclose: false)
        SharedKernel::Generic::Processes::ParentOnly.keep(io, process)
      end
      private_class_method(:taken)

      private def serve(input)
        # The red rabbit tests and the green rabbit test come on standard
        # input, and each child gets nothing there, so no poka-yoke reads the
        # next.
        commands = SharedKernel::Generic::Processes::LineReader.new(input.dup)
        input.reopen(File::NULL)
        ready(commands).serve
      ensure
        # The orchestrator closes its end when it has no more to give, so a
        # child still running then is one it gave up on.
        @children.stop
      end

      private def ready(commands)
        poka_yokes = LoadedPokaYokes.of(@runner, @relay)
        @relay.ready
        Orders.new(commands, @children, ForkedWorks.new(@runner, poka_yokes, @folder))
      end
    end
  end
end
