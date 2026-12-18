# frozen_string_literal: true

require_relative("../../support/project_side_stand_ins")
require "pym/project_process/fresh_green_rabbit_test"
require "pym/project_process/run_report"
require "pym/shared_kernel/protocol/run_messages/green_rabbit_test"
require "stringio"

module PokaYokeMutation
  # What the green rabbit test in a fresh process records with, with stand-ins for the runtime and
  # what would load the project, so it runs in this process on every system.
  class FreshGreenRabbitTestTest < Minitest::Test
    parallelize_me!

    include ProjectSideStandIns

    # A child of the fork parent starts the green rabbit test once the parent has loaded the
    # poka-yokes, so this process records with the holder that its details chose only from then on.
    def test_the_green_rabbit_test_records_with_its_holder_once_the_poka_yokes_loaded
      runtime = Runtime.new
      runner = Runner.new("passed", %w[A#test_a])
      run = SharedKernel::Protocol::RunMessages::GreenRabbitTest.within(5)
      work = ProjectProcess::FreshGreenRabbitTest.new(runner, run, GreenRabbitTestPokaYokes, :counting)
      work.call(ProjectProcess::RunReport.new(StringIO.new), runtime)

      assert_equal([[:load_poka_yokes], :counting], [runner.calls.first, runtime.recording])
    end
  end
end
