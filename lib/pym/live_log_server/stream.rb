# frozen_string_literal: true

module PokaYokeMutation
  module LiveLogServer
    class Stream
      HEAD = "HTTP/1.1 200 OK\r\nContent-Type: text/event-stream\r\nCache-Control: no-store\r\n" \
        "X-Content-Type-Options: nosniff\r\n\r\n"
      FINISHED = "event: finished\ndata: null\n\n"
      private_constant(:HEAD, :FINISHED)

      def initialize
        @frames = []
        @listeners = []
        @finished = false
      end

      def add(data)
        push("event: mutant-tested\ndata: #{data}\n\n")
      end

      def finish
        push(FINISHED) unless @finished
        @finished = true
        nil
      end

      def join(connection)
        connection.queue([HEAD, *@frames].join)
        connection.listen
        @listeners << connection
        nil
      end

      def leave(connection)
        @listeners.delete(connection)
        nil
      end

      private def push(frame)
        @frames << frame
        @listeners.each { |listener| listener.queue(frame) }
        nil
      end
    end
  end
end
