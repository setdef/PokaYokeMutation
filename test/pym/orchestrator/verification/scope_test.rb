# frozen_string_literal: true

require_relative("../../../support/pipeline_run")
require_relative("../../../support/sample_values")
require_relative("../../../test_helper")
require "pym/orchestrator/scope"
require "stringio"

module PokaYokeMutation
  # Checks that a verification limited to part of the project runs only the
  # red rabbits of that part through the poka-yokes, and that the pipeline can
  # stop once it has found the red rabbits.
  class VerificationScopeTest < Minitest::Test
    Location = SharedKernel::Verification::Location
    Position = SharedKernel::Verification::Position
    private_constant(:Location, :Position)

    parallelize_me!

    include PipelineRun
    include SampleValues

    def first_line
      place = File.join(File.realpath(@root), "lib/cart.rb")
      range = Location.new(Position.new(1, 1), Position.new(2, 1))
      Orchestrator::Scope::Areas.new(@root, [Orchestrator::Scope::Area.new(place:, range:)])
    end

    def pipeline(isolations, log = Orchestrator::Log.new(StringIO.new))
      verification(isolations, log:)
    end

    def completed_ids(reporter)
      reporter.events.grep(Orchestrator::Events::RedRabbitTestCompleted).map { |event| event.result.red_rabbit.id }
    end

    def test_a_run_runs_and_reports_only_the_red_rabbits_that_its_target_keeps
      pipeline(Isolations.new(found:)).call(config, first_line)

      assert_equal([1], completed_ids(@reporters.first))
    end

    def test_the_red_rabbits_of_the_target_come_without_a_green_rabbit_test_or_a_cache
      isolations = Isolations.new(found:)
      found = pipeline(isolations).discover(config, first_line)

      assert_equal([[1], [], []], [found.red_rabbits.map(&:id), isolations.calls, @reporters.first.events])
    end

    def test_the_status_of_the_stage_is_gone_once_the_red_rabbits_have_come
      status = StatusRecorder.new
      pipeline(Isolations.new(found:), Orchestrator::Log.new(StringIO.new, status:)).discover(config)

      assert_equal(1, status.hidden)
    end

    # Counts the times that a log took its status away.
    class StatusRecorder
      attr_reader :hidden

      def initialize
        @hidden = 0
      end

      def show(_text)
        nil
      end

      def hide
        @hidden += 1
      end

      def beside
        yield
      end
    end
  end
end
