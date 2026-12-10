# frozen_string_literal: true

require_relative("../../../test_helper")
require "pym/orchestrator/mutation_server/outbox"
require "stringio"

module PokaYokeMutation
  # Checks how the server writes a message for the client.
  class MutationServerOutboxTest < Minitest::Test
    parallelize_me!

    def test_it_writes_each_message_after_a_header_that_gives_its_length_in_bytes
      out = StringIO.new(String.new(encoding: Encoding::BINARY))
      Orchestrator::MutationServer::Outbox.new(out).deliver({ jsonrpc: "2.0", id: 1, result: { text: "é" } })

      assert_equal(
        %(Content-Length: 47\r\n\r\n{"jsonrpc":"2.0","id":1,"result":{"text":"é"}}),
        out.string.force_encoding(Encoding::UTF_8)
      )
    end
  end
end
