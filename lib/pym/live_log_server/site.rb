# frozen_string_literal: true

require_relative "request"
require_relative "stream"

module PokaYokeMutation
  module LiveLogServer
    class Site
      PAGE = "HTTP/1.1 200 OK\r\nContent-Type: text/html; charset=utf-8\r\nContent-Length: %<length>d\r\n" \
        "Cache-Control: no-store\r\nReferrer-Policy: no-referrer\r\nX-Content-Type-Options: nosniff\r\n" \
        "Connection: close\r\n\r\n"
      REFUSAL = "HTTP/1.1 %<status>s\r\nContent-Length: 0\r\nConnection: close\r\n\r\n"
      private_constant(:PAGE, :REFUSAL)

      def initialize(token:, host:, page:)
        @token = token
        @host = host
        @page = page.b
        @stream = Stream.new
      end

      def hear(connection)
        head = connection.hear
        answer(Request.parse(head), connection) if head
      end

      def answer(request, connection)
        verdict = verdict(request)
        (verdict == :events) ? @stream.join(connection) : connection.answer(verdict)
      end

      def add(data)
        @stream.add(data)
      end

      def finish
        @stream.finish
      end

      def leave(connection)
        @stream.leave(connection)
      end

      private def verdict(request)
        return format(REFUSAL, status: "400 Bad Request") unless request

        refusal = request.refusal(@host)
        refusal ? format(REFUSAL, status: refusal) : route(request.target)
      end

      private def route(target)
        return :events if @token.leads?(target, "events")
        return format(PAGE, length: @page.bytesize).b + @page if @token.leads?(target, "")

        format(REFUSAL, status: "404 Not Found")
      end
    end
  end
end
