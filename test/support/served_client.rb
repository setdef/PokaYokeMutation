# frozen_string_literal: true

require_relative("../test_helper")
require "json"

# The client's end of `pym serve stdio`, as the VS Code plugin talks to
# it: it writes each request after a Content-Length header, and reads each
# message that the server writes, with a bound on each wait, so that a server
# that never answers fails the test rather than holding it.
class ServedClient
  # The server wrote nothing for this long.
  class Silent < StandardError
  end

  WAIT_SECONDS = 120
  private_constant(:WAIT_SECONDS)

  def initialize(input, output)
    @input = input.binmode
    @output = output.binmode
    @next_id = 0
  end

  # Writes a request, and gives its ID.
  def request(method, **params)
    @next_id += 1
    send_text(JSON.generate({ jsonrpc: "2.0", id: @next_id, method:, params: }))
    @next_id
  end

  # Writes a message with the bytes of `text` as its body.
  def send_text(text)
    @input.write("Content-Length: #{text.bytesize}\r\n\r\n#{text}")
    @input.flush
  end

  # The messages up to and with the answer to the request `id`.
  def until_answer(id)
    messages = []
    messages << next_message until messages.last&.dig(:id) == id
    messages
  end

  # Ends the server's input, as an editor that closes does.
  def hang_up
    @input.close
  end

  # Every byte that the server writes until it closes its output, read as
  # messages. Bytes that aren't a whole message fail the read.
  def rest
    messages = []
    while (message = next_message(allow_end: true))
      messages << message
    end
    messages
  end

  private def next_message(allow_end: false)
    header = read_header(allow_end)
    return unless header

    length = Integer(header[/\AContent-Length: (\d+)\r\n\r\n\z/, 1], 10)
    JSON.parse(read_bytes(length), symbolize_names: true)
  end

  private def read_header(allow_end)
    header = String.new(encoding: Encoding::BINARY)
    until header.end_with?("\r\n\r\n")
      byte = read_bytes(1, allow_end: allow_end && header.empty?)
      return unless byte

      header << byte
    end
    header
  end

  private def read_bytes(count, allow_end: false)
    bytes = String.new(encoding: Encoding::BINARY)
    while bytes.bytesize < count
      raise(Silent, "The server wrote nothing for #{WAIT_SECONDS} seconds.") unless @output.wait_readable(WAIT_SECONDS)

      chunk = @output.read_nonblock(count - bytes.bytesize, exception: false)
      return if chunk.nil? && allow_end
      raise(EOFError, "The server's output ended inside a message.") if chunk.nil?

      bytes << chunk unless chunk == :wait_readable
    end
    bytes
  end
end
