# frozen_string_literal: true

require_relative "glob_alternatives"
require_relative "matched_path"

module PokaYokeMutation
  module SharedKernel
    module Generic
      module ProjectPaths
        class GlobPattern
          LAST_SEGMENT = %r{(?:\A|/)\*\*\z}n
          private_constant(:LAST_SEGMENT)

          def initialize(pattern)
            @pattern = pattern
            @alternatives = GlobAlternatives.new(pattern).to_a
          end

          def listed(base)
            [*as_written.flat_map { |each| Dir.glob(each, base:) }, *files_below(base)]
          end

          def as_written
            return [@pattern] if below_folders.empty?

            tagged(@alternatives.grep_v(LAST_SEGMENT))
          end

          def below_folders
            tagged(@alternatives.grep(LAST_SEGMENT).map { |each| "#{each}/*" })
          end

          private def tagged(names)
            # The alternatives are bytes while LAST_SEGMENT reads them, because Ruby
            # warns for a binary regexp against a letter outside ASCII, and raises
            # for bytes that aren't UTF-8. Each goes back to the pattern's encoding.
            names.map { |each| String.new(each, encoding: @pattern.encoding) }
          end

          private def files_below(base)
            names = below_folders.flat_map { |each| Dir.glob(each, base:) }
            names.select { |name| MatchedPath.new(File.absolute_path(name.b, base.b)).selectable? }
          end
        end
      end
    end
  end
end
