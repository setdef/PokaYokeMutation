# frozen_string_literal: true

module PokaYokeMutation
  module SharedKernel
    module Protocol
      module Cache
        class Index < Data.define(:name, :extension)
          SEPARATOR = "\0"
          NUL_IN_PATH = "A path holds a NUL byte, which no file's path can hold, so the cache can't list it."
          private_constant(:NUL_IN_PATH, :SEPARATOR)

          def self.check(paths)
            # The paths and nothing else, with NUL between them, because no path
            # holds a NUL. Reading it takes String#split, so reading the cache
            # needs no format library. The project process loads json anyway, for
            # the runs and messages that cross its pipes.
            raise(ArgumentError, NUL_IN_PATH) if paths.any? { |path| path.include?(SEPARATOR) }

            nil
          end

          def write(directory, entries)
            # Each entry goes to a file named by its place in the index, so no
            # name that the project chose becomes part of a path in the cache.
            entries.each_value.with_index { |entry, place| yield(file(directory, place), entry) }
            # Each path goes in as its bytes, because Ruby tags a path from the
            # file system with the file system's encoding and a path from the
            # configuration with UTF-8, and a join of two strings in encodings
            # that don't match, each with a letter outside ASCII, raises.
            File.binwrite(File.join(directory, name), entries.keys.map(&:b).join(SEPARATOR))
            nil
          end

          def table(directory)
            # The index stays binary: a path from a file name that isn't valid
            # UTF-8 would make a UTF-8 string raise when it is split, and
            # PathKey tags each key as the lookups need.
            paths = File.binread(File.join(directory, name)).split(SEPARATOR)
            paths.each_with_index.to_h { |path, place| [path, file(directory, place)] }
          end

          private def file(directory, place)
            File.join(directory, "#{place}#{extension}")
          end

          # @dynamic name, extension
        end
      end
    end
  end
end
