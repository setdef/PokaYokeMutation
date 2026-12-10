# frozen_string_literal: true

require_relative "../../shared_kernel/generic/project_paths/boundary/path_containment"
require_relative "spots"

module PokaYokeMutation
  module Orchestrator
    module Scope
      class Areas
        attr_reader :areas

        def initialize(root, areas, case_sensitive: File::FNM_SYSCASE.zero?)
          @root = root
          @areas = areas
          @containment = SharedKernel::Generic::ProjectPaths::Boundary::PathContainment.new(case_sensitive)
        end

        def files(names)
          names.select { |name| held?(whole(name)) }
        end

        def limit(result)
          spots = Spots.new(@root, result.texts)
          result.keeping { |red_rabbit| selected?(spots.of(red_rabbit)) }
        end

        private def held?(path)
          @areas.any? { |area| area.holds?(path, @containment) }
        end

        private def selected?(spot)
          @areas.any? { |area| area.selects?(spot, @containment) }
        end

        private def whole(name)
          File.realpath(name, @root)
        end

        # @dynamic areas
      end
    end
  end
end
