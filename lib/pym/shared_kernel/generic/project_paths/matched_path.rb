# frozen_string_literal: true

module PokaYokeMutation
  module SharedKernel
    module Generic
      module ProjectPaths
        class MatchedPath
          def initialize(whole)
            @whole = whole
          end

          def selectable?
            # Dir.glob lists only names that exist, so one that File.exist? denies
            # is a link to nothing. It stays, and the boundary refuses it by name.
            File.file?(@whole) || !File.exist?(@whole) || leads_to_file?
          end

          private def leads_to_file?
            # On Windows, File.file? says false for a link to a file that the
            # account can't read, so a link is asked of its target. It stays too,
            # and the boundary refuses it by name.
            File.symlink?(@whole) && File.file?(File.realpath(@whole))
          end
        end
      end
    end
  end
end
