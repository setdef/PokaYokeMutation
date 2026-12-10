# frozen_string_literal: true

require_relative "error"

module PokaYokeMutation
  module ProjectProcess
    module Runtime
      module Templates
        class Record
          def initialize
            # Two threads can render at once.
            @lock = Mutex.new
            @shared = {}
            @unswitched = {}
          end

          def shared(paths, way)
            # Only a text that two or more templates have is shared.
            @lock.synchronize { @shared[paths] ||= way } if paths.size > 1
            nil
          end

          def unswitched(path, where)
            @lock.synchronize { @unswitched[path] ||= where }
            nil
          end

          def texts
            @lock.synchronize { @shared.dup }
          end

          def compiles
            @lock.synchronize { @unswitched.dup }
          end

          def check
            compiled = compiles
            shared = texts
            raise(Error.new(compiled, shared)) unless compiled.empty? && shared.empty?
          end
        end
      end
    end
  end
end
