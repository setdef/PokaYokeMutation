# frozen_string_literal: true

require_relative("isolation_stand_ins")

module PokaYokeMutation
  # Stand-ins for what the code in a project process drives: a test runner, the
  # finisher, and the runtime.
  module ::ProjectSideStandIns
    # A test runner that loads the tests with the IDs +loaded+, or raises
    # +loaded+ when it is an exception, runs every test it's given, with
    # +status+, says it loaded the files +loaded_files+ with `load`, and records
    # the calls it gets.
    class Runner
      PokaYokeResult = SharedKernel::Verification::PokaYokeResult
      private_constant(:PokaYokeResult)

      attr_reader :calls, :loaded_files

      def initialize(status = "passed", loaded = [], loaded_files: [])
        @status = status
        @loaded = loaded
        @loaded_files = loaded_files
        @calls = []
      end

      def load_poka_yokes
        @calls << [:load_poka_yokes]
        raise(@loaded) if @loaded.is_a?(Exception)

        @loaded.map { |id| SharedKernel::Verification::PokaYoke.new(id:, name: id, file: nil, location: nil) }
      end

      def run(poka_yoke_ids, bail:, observer:)
        @calls << [:run, poka_yoke_ids, bail]
        poka_yoke_ids.map do |id|
          poka_yoke = SharedKernel::Verification::PokaYoke.new(id:, name: id, file: nil, location: nil)
          observer.poka_yoke_started(poka_yoke)
          PokaYokeResult.new(poka_yoke:, status: @status, failure_message: nil, duration_ms: 1.0).tap do |result|
            observer.poka_yoke_finished(result)
          end
        end
      end
    end

    # Runs the block through the report, and records the code that would end
    # the process.
    class Finisher
      attr_reader :code

      def call(report, &)
        @code = report.conclude(&)
      end
    end

    # Records the red rabbit it makes active and its hit limit, the holder of the green rabbit
    # test it started, and the folder where it records the hits of forked processes, and says
    # that the red rabbit's code ran +hits+ times past any hit limit.
    class Runtime
      attr_reader :active, :hit_limit, :green_rabbit_test, :forks, :recording

      def initialize(hits = nil)
        @hits = hits
      end

      def activate_red_rabbit(id)
        @active = id
      end

      def limit_hits(limit)
        @hit_limit = limit
      end

      def hits_past(_limit)
        @hits
      end

      def start_green_rabbit_test(holder)
        @green_rabbit_test = holder
      end

      def record_forks(folder)
        @forks = folder
      end

      def record_with(holder)
        @recording = holder
      end
    end

    # The poka-yokes of a green rabbit test, with a recorder of their own and a
    # loader whose check passes, so a green rabbit test in this process leaves
    # its recorder alone.
    module GreenRabbitTestPokaYokes
      def self.new(runner, poka_yoke_ids)
        runtime = ProjectProcess::Runtime
        runtime::GreenRabbitTestPokaYokes.new(runner, poka_yoke_ids, runtime::Recorder.new, Loader.new)
      end
    end

    # A mode of the entry point that records what it was built with.
    Mode = Struct.new(:runner, :details) do
      def self.build(runner, details)
        new(runner, details)
      end

      def call
        :called
      end
    end

    public_constant(:Mode)

    # Records the arguments of each call it gets.
    class Calls
      attr_reader :calls

      def initialize
        @calls = []
      end

      def call(*arguments)
        @calls << arguments
      end
    end

    # A loader that records the cache's directory it installs from, whether it
    # installed the template hooks and the watch, and whether it ran the
    # loading check, which raises +error+ when one is given,
    # and otherwise gives +before_hook+, the files that loaded before the hook.
    class Loader
      attr_reader :installed, :hooked, :watched, :checked

      def initialize(error = nil, before_hook = [])
        @error = error
        @before_hook = before_hook
        @checked = false
      end

      def install(directory)
        @installed = directory
      end

      def hook(directory)
        @hooked = directory
      end

      def watch
        @watched = true
      end

      def check
        @checked = true
        raise(@error) if @error

        @before_hook
      end

      def loaded
        ["/app/test/test_helper.rb"]
      end
    end
  end
end
