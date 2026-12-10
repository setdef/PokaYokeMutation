# frozen_string_literal: true

module PokaYokeMutation
  module SharedKernel
    module Generic
      module ProjectPaths
        class Boundary
          class RealPath
            def initialize(path, whole, refusal)
              @path = path
              @whole = whole
              @refusal = refusal
            end

            def to_s
              File.realpath(@whole)
            rescue Errno::ENOENT, Errno::ELOOP
              raise unless File.symlink?(@whole)

              raise(@refusal.dangling(@path))
            rescue Errno::EACCES
              raise(@refusal.unreadable(@path))
            end
          end
        end
      end
    end
  end
end
