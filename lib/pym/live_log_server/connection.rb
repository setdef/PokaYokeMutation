# frozen_string_literal: true

require_relative "backlog"
require_relative "head"

module PokaYokeMutation
  module LiveLogServer
    class Connection
      def initialize(socket, deadline)
        @socket = socket
        @head = Head.new(deadline)
        @backlog = Backlog.new
        @state = :hearing
      end

      def to_io
        @socket
      end

      def deadline
        @head.deadline if @state == :hearing
      end

      def hear
        heard = @head.read(@socket)
        return close unless heard

        heard if heard.is_a?(String) && @state == :hearing
      end

      def answer(bytes)
        queue(bytes)
        become(:ending)
      end

      def listen
        become(:listening)
      end

      def queue(bytes)
        # A page that reads none of what it is sent is dropped, so its backlog never holds up an
        # event. Its browser connects again and hears every event.
        @backlog.add(bytes)
        close if @backlog.over?
        nil
      end

      def flush
        @backlog.write_to(@socket)
        close if @state == :ending && @backlog.empty?
        nil
      rescue SystemCallError, IOError
        close
      end

      def waiting?
        !@backlog.empty? && !closed?
      end

      def expire(now)
        close if (deadline || Float::INFINITY) <= now
        nil
      end

      def closed?
        @state == :closed
      end

      def close
        @state = :closed
        @socket.close unless @socket.closed?
        nil
      end

      private def become(state)
        @state = state unless closed?
        nil
      end
    end
  end
end
