# frozen_string_literal: true

require_relative "path_key"

module PokaYokeMutation
  module SharedKernel
    module Protocol
      module Cache
        class LookupTable < Data.define(:files, :names, :separator, :paths)
          def self.of(paths, separator)
            # Under both its keys, because one process gives the hook the real
            # path for a file it finds through $LOAD_PATH or require_relative,
            # and the path as written for an absolute require.
            files = paths
              .map { |path, file| PathKey.of_file(path, separator).to(file) }
              .reduce({}, :merge)
            Ractor.make_shareable(new(files:, names: PathKey.names(files.keys), separator:, paths: paths.keys))
          end

          def file(path)
            own = key(path)
            files[own] || resolved(path, own)
          end

          def instrumented?(path)
            # The real path finds the file as well, because a path through a
            # symbolic link that the table doesn't know names the file too.
            PathKey.of_file(path, separator).any? { |key| files.key?(key) }
          end

          def key(path)
            PathKey.of(path, separator)
          end

          def unserved(features, served)
            # Only the path itself can show that the hook served a file, because
            # the hook may have served it under another path, and Ruby records a
            # loaded file under the path that it was given.
            features.select { |feature| instrumented?(feature) && !served.include?(key(feature)) }
          end

          private def resolved(path, own)
            # A load through a second symbolic link, or in another letter case on a
            # file system that folds it, gives a path that the table doesn't have,
            # and a load adds nothing to $LOADED_FEATURES, so the loading check
            # can't see the miss. The real path costs a system call, so it is
            # resolved only for a file whose base name an instrumented file has, and
            # the hook pays it for no other file. On macOS, in a table of 500
            # files, it cost 30 to 40 microseconds for a symbolic link to an
            # instrumented file, and a lookup without it 0.2 to 0.4.
            return unless names.include?(PathKey.name(own))

            files[PathKey.of_file(PathKey.located(path), separator).resolved]
          end

          private_class_method(:new)

          # @dynamic files, names, separator, paths
        end
      end
    end
  end
end
