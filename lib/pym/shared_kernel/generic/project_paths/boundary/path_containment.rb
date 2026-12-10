# frozen_string_literal: true

module PokaYokeMutation
  module SharedKernel
    module Generic
      module ProjectPaths
        class Boundary
          class PathContainment
            def initialize(case_sensitive)
              @case_sensitive = case_sensitive
            end

            def inside?(path, root)
              folded = fold(path)
              folded == fold(root) || folded.start_with?(fold(File.join(root, "")))
            end

            private def fold(name)
              @case_sensitive ? name : name.downcase
            end
          end
        end
      end
    end
  end
end
