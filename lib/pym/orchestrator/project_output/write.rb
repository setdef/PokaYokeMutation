# frozen_string_literal: true

require_relative "../../shared_kernel/generic/project_paths/boundary/path_containment"
require_relative "write_target"

module PokaYokeMutation
  module Orchestrator
    module ProjectOutput
      class Write
        def initialize(root, case_sensitive: File::FNM_SYSCASE.zero?)
          @containment = SharedKernel::Generic::ProjectPaths::Boundary::PathContainment.new(case_sensitive)
          # As bytes, as Boundary holds its root.
          @root = File.expand_path(root).b
        end

        def target(path)
          WriteTarget.new(File.absolute_path(path.b, @root)).to_s
        end

        def inside?(target)
          @containment.inside?(target, File.realpath(@root))
        end
      end
    end
  end
end
