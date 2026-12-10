# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    module Isolation
      class Backlog
        def initialize(io)
          @io = io
          @bytes = +"".b
        end

        def push(line)
          @bytes << line.b
          flush
        end

        def flush
          return if @bytes.empty?

          written = @io.write_nonblock(@bytes, exception: false)
          @bytes.bytesplice(0, written, "") if written.is_a?(Integer)
          nil
        end

        def pipes
          @bytes.empty? ? [] : [@io]
        end
      end
    end
  end
end
