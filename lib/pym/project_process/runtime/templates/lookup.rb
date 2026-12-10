# frozen_string_literal: true

require_relative "match"

module PokaYokeMutation
  module ProjectProcess
    module Runtime
      module Templates
        class Lookup
          def initialize(table, cache)
            @table = table
            @cache = cache
            @originals = nil
            # By identity: a library that read a file at a path hands the same
            # string to its engine.
            @placed = ObjectSpace::WeakMap.new
          end

          def matches(given, path)
            path ? at(given, path) : Match.nearest(alone(given))
          end

          private def at(given, path)
            # A path that a library gives names the template, so the text of a
            # file that no pattern selects is never served another template's
            # instrumented text, even when the two texts are the same.
            file = @table.file(path)
            found = file && Match.of(file, @cache.original(file), given.b)
            # The text stays its own when the library that read it at that path
            # hands it to an engine without the path.
            @placed[given] = true unless found
            [found].compact
          end

          private def alone(given)
            return [] if @placed.key?(given)

            bytes = given.b
            originals.filter_map { |file, original| Match.of(file, original, bytes) }
          end

          private def originals
            # Read at the first lookup without a path, so a process that renders
            # no template that way reads none.
            @originals ||= @table.files.values.uniq.to_h { |file| [file, @cache.original(file)] }
          end
        end
      end
    end
  end
end
