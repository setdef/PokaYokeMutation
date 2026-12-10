# frozen_string_literal: true

require_relative("../../../test_helper")
require "json"
require "pym/orchestrator/configure/error"
require "pym/orchestrator/mutation_server/session"
require "stringio"

module PokaYokeMutation
  # Checks how the server answers each message, and that it goes on after
  # every error but one that ends the command.
  class MutationServerSessionTest < Minitest::Test
    Configure = Orchestrator::Configure
    MutationServer = Orchestrator::MutationServer
    private_constant(:Configure, :MutationServer)

    parallelize_me!

    # A method that answers with its params, or raises what it is given.
    class Echo
      def initialize(raises = nil)
        @raises = raises
      end

      def call(params)
        raise(@raises) if @raises

        params
      end
    end

    def frame(text)
      "Content-Length: #{text.bytesize}\r\n\r\n#{text}"
    end

    def request(id, name, **params)
      frame(JSON.generate({ jsonrpc: "2.0", id:, method: name, params: }))
    end

    def answers(input, echo = Echo.new)
      out = StringIO.new
      frames = MutationServer::Frames.new(StringIO.new(input))
      MutationServer::Session.new(frames, MutationServer::Outbox.new(out), { echo: }.transform_keys(&:to_s)).call
      texts = out.string.split(/Content-Length: \d+\r\n\r\n/)
      texts.shift
      texts.map { |text| JSON.parse(text, symbolize_names: true) }
    end

    def test_it_answers_each_request_in_turn_with_its_id_until_the_input_ends
      replies = answers(request(1, "echo", a: 1) + request("b", "echo"))

      assert_equal([[1, { a: 1 }], ["b", {}]], replies.map { |reply| reply.values_at(:id, :result) })
    end

    def test_a_method_that_the_server_lacks_is_an_error_and_the_next_request_is_answered
      replies = answers(request(1, "shutdown") + request(2, "echo"))

      assert_equal(
        [{ code: -32_601, message: 'The server has no method "shutdown".' }, {}],
        [replies.first[:error], replies.last[:result]]
      )
    end

    def test_framing_and_json_errors_are_answered_with_no_id
      replies = answers("#{frame('{')}Content-Length: x\r\n\r\n#{request(3, 'echo')}")

      assert_equal(
        [[nil, -32_700], [nil, -32_700], [3, nil]],
        replies.map { |reply| [reply[:id], reply.dig(:error, :code)] }
      )
    end

    def test_a_notification_gets_no_answer
      assert_empty(answers(frame('{"jsonrpc":"2.0","method":"echo"}')))
    end

    def test_an_error_that_stops_a_run_is_answered_with_the_message_a_run_writes
      reply = answers(request(4, "echo"), Echo.new(Configure::Error.new("No such option."))).first

      assert_equal({ code: -32_000, message: "No such option." }, reply[:error])
    end

    def test_a_bug_is_an_internal_error_with_the_report_that_a_run_writes
      message = answers(request(5, "echo"), Echo.new(ArgumentError.new("boom"))).first.dig(:error, :message)

      assert(message.start_with?("pym stopped because of a bug: ArgumentError: boom\n"))
    end

    def test_a_fault_that_a_method_raises_is_answered_with_the_requests_id
      fault = MutationServer::Fault.invalid_params("No.")

      assert_equal(
        [6, -32_602],
        answers(request(6, "echo"), Echo.new(fault)).first.then do |reply|
          [reply[:id], reply.dig(:error, :code)]
        end
      )
    end

    def test_a_signal_ends_the_session
      assert_raises(Interrupt) { answers(request(7, "echo"), Echo.new(Interrupt.new)) }
    end
  end
end
