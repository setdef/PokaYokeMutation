# frozen_string_literal: true

module PokaYokeMutation
  module SharedKernel
    module Generic
      module ProjectPaths
        class Boundary
          class FileAccess
            def initialize(path)
              @path = path
            end

            def readable?
              return true unless File.file?(@path)

              # Opening is the check, because on Windows an access control list keeps
              # the read from an account while File.readable? and the file's mode
              # say nothing of it.
              File.open(@path, "rb") { true }
            rescue Errno::EACCES
              false
            end
          end
        end
      end
    end
  end
end
