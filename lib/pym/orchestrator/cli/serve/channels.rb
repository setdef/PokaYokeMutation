# frozen_string_literal: true

require_relative("../mistake")
require_relative("socket_channel")
require_relative("socket_options")
require_relative("stdio_channel")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Serve
        class Channels
          CHANNEL = "pym serve takes one channel, stdio or socket."
          PORT = "The port of pym serve socket goes after --port, as in pym serve socket --port %<port>s."
          STDIO = "pym serve stdio doesn't take --port or --address, which are the flags of the channel socket."
          private_constant(:CHANNEL, :PORT, :STDIO)

          def initialize(stdin:, streams:)
            @stdin = stdin
            @streams = streams
            @named = {
              ["stdio"] => -> (options) { stdio(options) },
              ["socket"] => -> (options) { SocketOptions.new(options).on(self) },
            }
          end

          def named(words, options)
            channel = @named.fetch(words) { raise(Mistake, mistaken(words)) }
            channel.call(options)
          end

          def socket(address, port)
            SocketChannel.new(address:, port:, stderr: @streams.stderr)
          end

          private def mistaken(words)
            channel, = words
            port = String(words.last)
            return CHANNEL unless words.size == 2 && channel == "socket" && port.match?(/\A\d+\z/)

            format(PORT, port:)
          end

          private def stdio(options)
            raise(Mistake, STDIO) unless options.empty?

            StdioChannel.new(@stdin, @streams.stdout)
          end
        end
      end
    end
  end
end
