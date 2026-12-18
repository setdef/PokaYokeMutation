# frozen_string_literal: true

require_relative "green_rabbit_test_observer"
require_relative "loader"

module PokaYokeMutation
  module ProjectProcess
    module Runtime
      class GreenRabbitTestPokaYokes
        def initialize(runner, poka_yoke_ids, recorder = RECORDER, loader = Loader)
          @runner = runner
          @poka_yoke_ids = poka_yoke_ids
          @recorder = recorder
          @loader = loader
        end

        def call(observer)
          green_rabbit_test = GreenRabbitTestObserver.new(observer, @recorder)
          @runner.run(@poka_yoke_ids, bail: true, observer: green_rabbit_test)
          # After the tests, because a test can load an instrumented file too.
          before_hook = @loader.check
          green_rabbit_test.result.with(
            files_loaded_before_hook: before_hook,
            files_loaded: @loader.loaded + @runner.loaded_files,
            hit_counts: HIT_COUNTS.to_h
          )
        end
      end
    end
  end
end
