# frozen_string_literal: true

require_relative "boundary/file_access"
require_relative "boundary/path_containment"
require_relative "boundary/real_path"
require_relative "boundary/refusal"
require_relative "glob_alternatives"

module PokaYokeMutation
  module SharedKernel
    module Generic
      module ProjectPaths
        class Boundary
          def initialize(root, case_sensitive: File::FNM_SYSCASE.zero?, refusals: Refusal)
            @containment = PathContainment.new(case_sensitive)
            # As bytes, because a pattern that isn't valid UTF-8 and a root with a
            # letter outside ASCII make File.absolute_path raise otherwise.
            @root = File.expand_path(root).b
            @refusal = refusals.new(@root)
          end

          def outside_pattern?(pattern)
            GlobAlternatives.new(pattern).to_a.any? do |alternative|
              !@containment.inside?(File.absolute_path(alternative, @root), @root)
            end
          end

          def keep_inside(paths)
            paths.each do |path|
              real = real_path(path)
              refuse(path, real) unless @containment.inside?(real, real_root)
              raise(@refusal.unreadable(path)) unless FileAccess.new(real).readable?
            end
          end

          def contains?(path)
            @containment.inside?(real_path(path), real_root)
          end

          private def real_path(path)
            RealPath.new(path, File.absolute_path(path.b, @root), @refusal).to_s
          end

          private def real_root
            @real_root ||= File.realpath(@root)
          end

          private def refuse(path, real)
            raise(@refusal.outside(path, real))
          end
        end
      end
    end
  end
end
