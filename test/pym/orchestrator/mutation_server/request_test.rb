# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/orchestrator/mutation_server/envelope"
require "pym/orchestrator/mutation_server/json_text"

module PokaYokeMutation
  # Checks which JSON-RPC messages the server takes as requests, and what it
  # answers for the rest.
  class MutationServerRequestTest < Minitest::Test
    parallelize_me!

    Fault = Orchestrator::MutationServer::Fault
    private_constant(:Fault)

    # The request in a message's body, as the server reads it.
    def read(body)
      Orchestrator::MutationServer::Envelope.request(Orchestrator::MutationServer::JsonText.parse(body))
    end

    def fault(body)
      read(body)

      flunk("No fault for #{body}")
    rescue Fault => e
      [e.code, e.message, e.id]
    end

    def test_it_reads_the_id_the_method_and_the_params
      request = read('{"jsonrpc":"2.0","id":7,"method":"discover","params":{"files":[]}}')

      assert_equal([7, "discover", { files: [] }], [request.id, request.name, request.params])
    end

    def test_a_request_without_params_has_none
      assert_empty(read('{"jsonrpc":"2.0","id":"a","method":"configure"}').params)
    end

    def test_a_notification_and_a_response_need_no_answer
      assert_equal([nil, nil], [read('{"jsonrpc":"2.0","method":"x"}'), read('{"jsonrpc":"2.0","id":1,"result":{}}')])
    end

    # The rest of the line is the JSON parser's, whose words differ between
    # its versions.
    def test_text_that_isnt_json_is_a_parse_error
      code, message, id = fault("{")

      assert_equal([-32_700, true, nil], [code, message.start_with?("The message isn't JSON: "), id])
    end

    def test_bytes_that_arent_utf8_are_a_parse_error
      assert_equal([-32_700, "The message isn't UTF-8 text.", nil], fault("\"\xFF\"".b))
    end

    def test_json_that_isnt_an_object_is_an_invalid_request
      assert_equal([-32_600, "The message isn't a JSON-RPC request: it isn't an object.", nil], fault("[]"))
    end

    def test_a_request_of_another_version_is_invalid_and_its_answer_has_its_id
      assert_equal(
        [-32_600, 'The message isn\'t a JSON-RPC request: its "jsonrpc" isn\'t "2.0".', 3],
        fault('{"jsonrpc":"1.0","id":3,"method":"x"}')
      )
    end

    def test_an_id_that_is_neither_text_nor_a_whole_number_is_invalid
      assert_equal(
        [-32_600, 'The message isn\'t a JSON-RPC request: its "id" is neither a string nor a whole number.', nil],
        fault('{"jsonrpc":"2.0","id":1.5,"method":"x"}')
      )
    end

    def test_a_method_that_isnt_text_is_invalid
      assert_equal(
        [-32_600, 'The message isn\'t a JSON-RPC request: its "method" isn\'t a string.', 1],
        fault('{"jsonrpc":"2.0","id":1,"method":2}')
      )
    end

    def test_params_that_arent_an_object_are_invalid_params
      assert_equal(
        [-32_602, 'The "params" of a request to this server are an object.', 1],
        fault('{"jsonrpc":"2.0","id":1,"method":"x","params":[1]}')
      )
    end
  end
end
