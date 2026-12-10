# frozen_string_literal: true

require_relative("../test_helper")

# Stands in for a browser's socket in the tests of the report's server.
module RealTimeFakeSocket
  # A socket that gives what a test lists and takes as much as a test allows.
  class FakeSocket
    attr_reader :written

    def initialize(reads: [], takes: nil)
      @reads = reads
      @takes = takes
      @written = +""
      @closed = false
    end

    def read_nonblock(_bytes, exception:)
      raise(ArgumentError) if exception

      reply = @reads.shift
      reply.is_a?(Exception) ? raise(reply) : reply
    end

    def write_nonblock(bytes, exception:)
      raise(ArgumentError) if exception
      raise(@takes) if @takes.is_a?(Exception)

      taken = bytes.byteslice(0, @takes || bytes.bytesize).to_s
      @written << taken
      taken.empty? ? :wait_writable : taken.bytesize
    end

    def close
      @closed = true
    end

    def closed?
      @closed
    end
  end
end
