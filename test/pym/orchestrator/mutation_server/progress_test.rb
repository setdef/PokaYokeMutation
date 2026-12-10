# frozen_string_literal: true

require_relative("../../../test_helper")
require "json"
require "pym/orchestrator/events"
require "pym/orchestrator/mutation_server/outbox"
require "pym/orchestrator/mutation_server/progress"
require "pym/orchestrator/red_rabbit_result"
require "pym/shared_kernel/generic/unsupported_error"
require "pym/shared_kernel/verification/red_rabbit"
require "stringio"

module PokaYokeMutation
  # Checks the notification that the server sends for each result of a run.
  class MutationServerProgressTest < Minitest::Test
    parallelize_me!

    TEXT = "def total(a, b)\n  a + b\nend\n"
    RED_RABBIT = SharedKernel::Verification::RedRabbit.new(
      id: 4,
      file: "lib/cart.rb",
      construct_name: "ArithmeticOperator",
      start_offset: 18,
      end_offset: 23,
      replacement: "a - b"
    )
    RESULT = Orchestrator::RedRabbitResult.unrun(RED_RABBIT, "NoControls")
    private_constant(:TEXT, :RED_RABBIT, :RESULT)

    def told(*events)
      out = StringIO.new
      progress = Orchestrator::MutationServer::Progress.new(Orchestrator::MutationServer::Outbox.new(out))
      events.each { |event| progress.call(event) }
      texts = out.string.split(/Content-Length: \d+\r\n\r\n/)
      texts.shift
      texts.map { |text| JSON.parse(text, symbolize_names: true) }
    end

    def read(name = "lib/cart.rb")
      Orchestrator::Events::SourcesRead.new(texts: { name => TEXT })
    end

    def test_each_result_is_a_notification_of_its_file_and_its_red_rabbit_as_the_report_holds_it
      note = told(read, Orchestrator::Events::RedRabbitTestCompleted.new(result: RESULT)).first
      red_rabbit = note.dig(:params, :files, :"lib/cart.rb", :mutants, 0)
      seen = [note[:method], red_rabbit[:id], red_rabbit[:status], red_rabbit.dig(:location, :start)]

      assert_equal(["reportMutationTestProgress", "4", "NoCoverage", { line: 2, column: 3 }], seen)
    end

    def test_other_events_send_nothing
      assert_empty(told(Orchestrator::Events::RunCompleted.new(results: [])))
    end

    def test_a_file_whose_name_isnt_utf8_stops_the_run_before_its_green_rabbit_test
      assert_raises(SharedKernel::Generic::UnsupportedError) { told(read("caf\xE9.rb".b)) }
    end
  end
end
