# frozen_string_literal: true

require_relative("../../support/project_side_stand_ins")
require "pym/project_process/forked_green_rabbit_test"
require "pym/project_process/run_report"
require "stringio"

module PokaYokeMutation
  # What the green rabbit test's forked child does, with stand-ins for what
  # would end the process, start the green rabbit test, or load the project, so
  # it runs in this process on every system.
  class ForkedGreenRabbitTestTest < Minitest::Test
    parallelize_me!

    include ProjectSideStandIns

    def green_rabbit_test(loader, holder = ProjectProcess::Runtime::Recording)
      runtime = ProjectSideStandIns::Runtime.new
      finisher = Finisher.new
      writer = StringIO.new
      ids = %w[A#test_a B#test_b]
      recorder = ProjectProcess::Runtime::Recorder.new
      poka_yokes = ProjectProcess::Runtime::GreenRabbitTestPokaYokes.new(Runner.new, ids, recorder, loader)
      work = ProjectProcess::ForkedGreenRabbitTest.new(poka_yokes, "/app/tmp/run", holder, runtime)
      report = ProjectProcess::RunReport.new(writer)
      finisher.call(report) { work.call(report) }
      [runtime, finisher, writer.string.lines.map { |line| JSON.parse(line) }]
    end

    def test_a_forked_green_rabbit_test_starts_the_green_rabbit_test_writes_each_poka_yoke_and_then_what_it_found
      runtime, finisher, lines = green_rabbit_test(Loader.new)

      assert_equal(["/app/tmp/run", 0], [runtime.forks, finisher.code])
      assert_equal(%w[started finished started finished result ended], lines.map { |line| line.keys.first })
      assert_equal(%w[A#test_a B#test_b], lines.dig(4, "result", "buckets").keys)
    end

    def test_a_forked_green_rabbit_test_records_with_the_holder_it_was_given
      holders = [ProjectProcess::Runtime::Recording, ProjectProcess::Runtime::Counting]
      started = holders.map { |holder| green_rabbit_test(Loader.new, holder).first.green_rabbit_test.class }

      assert_equal(holders, started)
    end

    def test_a_forked_green_rabbit_test_whose_loading_check_fails_ends_with_the_error
      error = ProjectProcess::Runtime::Loader::Error.new(["/app/lib/invoice.rb"], nil)
      _, finisher, lines = green_rabbit_test(Loader.new(error))

      assert_equal(1, finisher.code)
      assert_match(
        %r{\APokaYokeMutation::ProjectProcess::Runtime::Loader::Error: .*/app/lib/invoice\.rb}m, lines.last["error"]
      )
    end
  end
end
