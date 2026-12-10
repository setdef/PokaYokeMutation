# frozen_string_literal: true

require "English"
require "net/http"
require "openssl"
require "timeout"
require_relative("failure")
require_relative("shown")

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module Dashboard
        class Wire
          TIMED_OUT = "The dashboard didn't finish answering PUT %<url>s within %<limit>s seconds."
          FAILED = "PUT %<url>s failed: %<error>s"
          private_constant(:TIMED_OUT, :FAILED)

          def initialize(limit)
            @limit = limit
          end

          def call(uri, request)
            failing_as(uri) { send_to(uri, request) }
          end

          private def failing_as(uri)
            yield
          rescue SystemCallError,
            IOError,
            SocketError,
            Net::ProtocolError,
            Net::HTTPBadResponse,
            Net::HTTPHeaderSyntaxError,
            OpenSSL::OpenSSLError

            raise(Failure, format(FAILED, url: uri, error: Shown.text("#{$ERROR_INFO.class}: #{$ERROR_INFO}")))
          end

          private def send_to(uri, request)
            timeouts = { open_timeout: @limit, read_timeout: @limit, write_timeout: @limit }
            Timeout.timeout(@limit) do
              Net::HTTP.start(uri.host.to_s, uri.port, use_ssl: uri.scheme == "https", **timeouts) do |http|
                http.request(request)
              end
            end
          rescue Timeout::Error
            raise(Failure, format(TIMED_OUT, url: uri, limit: @limit))
          end
        end
      end
    end
  end
end
