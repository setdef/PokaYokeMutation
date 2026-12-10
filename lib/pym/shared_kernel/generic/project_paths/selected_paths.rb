# frozen_string_literal: true

require_relative "glob_pattern"

module PokaYokeMutation
  module SharedKernel
    module Generic
      module ProjectPaths
        class SelectedPaths
          LEAVE_OUT = "!"
          private_constant(:LEAVE_OUT)

          def initialize(root, patterns)
            @root = File.absolute_path(root)
            @bytes = @root.b
            @patterns = patterns
          end

          def to_a
            selected = @patterns.reduce([]) { |acc, elem| applied(elem, acc) }
            selected.uniq!
            selected.sort!
          end

          private def applied(pattern, selected)
            # The same Dir.glob that selects files finds the ones to leave out, so
            # that a pattern reads the case of letters, here and everywhere, as the
            # system does.
            return selected - listed(pattern.delete_prefix(LEAVE_OUT)) if pattern.start_with?(LEAVE_OUT)

            selected + listed(pattern)
          end

          private def listed(pattern)
            GlobPattern.new(pattern).listed(glob_base(pattern)).map { |path| File.absolute_path(path.b, @bytes) }
          end

          private def glob_base(pattern)
            # Dir.glob raises when the pattern and the base, each with a letter
            # outside ASCII, are in different encodings.
            pattern.ascii_only? ? @root : @root.dup.force_encoding(pattern.encoding)
          end
        end
      end
    end
  end
end
