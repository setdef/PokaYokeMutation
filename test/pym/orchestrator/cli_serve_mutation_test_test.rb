# frozen_string_literal: true

require_relative("../../support/cli_project")
require_relative("../../support/signals_run")
require "json"
require "pym/orchestrator/events"
require "pym/orchestrator/red_rabbit_result"
require "pym/shared_kernel/verification/red_rabbit"

module PokaYokeMutation
  # Checks that `pym serve` sends each result of a run as it comes, answers
  # once the run ends, and stops the run as TERM stops it when its input ends.
  class CLIServeMutationTestTest < Minitest::Test
    CLI = Orchestrator::CLI
    Events = Orchestrator::Events
    RedRabbitResult = Orchestrator::RedRabbitResult
    private_constant(:CLI, :Events, :RedRabbitResult)

    parallelize_me!

    include CLIProject

    TEXT = "def total(a, b) = a + b\n"
    RED_RABBIT = SharedKernel::Verification::RedRabbit.new(
      id: 1,
      file: "lib/cart.rb",
      construct_name: "ArithmeticOperator",
      start_offset: 18,
      end_offset: 23,
      replacement: "a - b"
    )
    EVENTS = [
      Events::SourcesRead.new(texts: { RED_RABBIT.file => TEXT }),
      Events::RedRabbitTestCompleted.new(result: RedRabbitResult.unrun(RED_RABBIT, "NoControls")),
    ].freeze
    private_constant(:TEXT, :RED_RABBIT, :EVENTS)

    # Stands in for the runs: tells the reporters that the file was read and
    # that its red rabbit ran through the poka-yokes, and then closes the
    # client's end of the input when `closing` holds it, as a client that hangs
    # up does.
    class Runs
      attr_reader :targets

      def initialize(closing)
        @closing = closing
        @targets = []
      end

      def verify(_config, target, reporters)
        @targets << target
        EVENTS.each { |event| reporters.each { |reporter| reporter.call(event) } }
        @closing&.close
      end
    end

    # Stands in for the pipeline that the runs come from.
    Verification = Data.define(:runs) do
      def served(_stderr)
        runs
      end
    end
    private_constant(:Verification)

    def frame(id, name, **params)
      text = JSON.generate({ jsonrpc: "2.0", id:, method: name, params: })
      "Content-Length: #{text.bytesize}\r\n\r\n#{text}"
    end

    def messages(out)
      texts = out.split(/Content-Length: \d+\r\n\r\n/)
      texts.shift
      texts.map { |text| JSON.parse(text, symbolize_names: true) }
    end

    # The input holds `input`, and ends after the run, or before it with
    # `hang_up`.
    def input(text, hang_up:)
      reader, writer = IO.pipe
      writer.write(text)
      writer.close if hang_up
      [reader, Runs.new(hang_up ? nil : writer)]
    end

    def test_each_result_is_a_notification_before_the_answer_which_holds_no_result
      stdin, runs = input(frame(1, "mutationTest", files: [{ path: "lib/cart.rb" }]), hang_up: false)
      outcome = pym("serve", "stdio", pipeline: Verification.new(runs), stdin:)
      note, answer = messages(outcome.out)
      status = note.dig(:params, :files, :"lib/cart.rb", :mutants, 0, :status)

      assert_equal(
        [0, "NoCoverage", { jsonrpc: "2.0", id: 1, result: { files: {} } }],
        [outcome.status, status, answer]
      )
    end

    def test_the_end_of_the_input_during_a_run_stops_it_as_term_does_and_ends_the_server
      err = StringIO.new
      signals = CLI::Terminal::Signals.new(err, trapper: SignalsRun::Trapper.new, limit: SignalsRun::Limit.new)
      stdin, runs = input(frame(1, "mutationTest"), hang_up: true)
      settings = { stdin:, stdout: StringIO.new, stderr: err, env: {}, root: Dir.pwd, signals: }
      status = CLI.call(%w[serve stdio], pipeline: Verification.new(runs), **settings)

      assert_equal([143, true], [status, err.string.include?("Stopping (TERM): ending the verification of a request")])
    end
  end
end
