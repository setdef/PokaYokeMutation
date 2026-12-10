# frozen_string_literal: true

require "socket"
require_relative "connection"

module PokaYokeMutation
  module LiveLogServer
    class Door
      HEARING = 10
      private_constant(:HEARING)

      attr_reader :connections

      def initialize(listener, clock)
        @listener = listener
        @clock = clock
        @connections = []
      end

      def to_io
        @listener.to_io
      end

      def now
        @clock.call
      end

      def take
        socket = @listener.accept_nonblock(exception: false)
        @connections << Connection.new(socket, now + HEARING) if socket.is_a?(TCPSocket)
        nil
      end

      def readers(others)
        [*others, *@connections]
      end

      def writers
        @connections.select(&:waiting?)
      end

      def wait(ending)
        deadlines = [*ending, *@connections.filter_map(&:deadline)]
        deadlines.empty? ? nil : [(deadlines.min || now) - now, 0.0].max
      end

      def sweep(site)
        @connections.each { |connection| connection.expire(now) }
        gone, @connections = @connections.partition(&:closed?)
        gone.each { |connection| site.leave(connection) }
      end

      def settled?(ending)
        return false unless ending

        writers.empty? || now >= ending
      end

      def shut
        @listener.close unless @listener.closed?
        nil
      end

      def close
        @connections.each(&:close)
        shut
      end

      # @dynamic connections
    end
  end
end
