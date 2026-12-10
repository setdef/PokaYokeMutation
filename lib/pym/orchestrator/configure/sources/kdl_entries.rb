# frozen_string_literal: true

require_relative("../error")
require_relative("kdl_names")
require_relative("kdl_node")

module PokaYokeMutation
  module Orchestrator
    class Configure
      module Sources
        class KdlEntries
          def initialize(origin)
            @names = KdlNames.new(origin)
          end

          def of(nodes)
            read = nodes.map { |node| KdlNode.new(node, [], @names) }
            problems = read.flat_map(&:problems)
            raise(Error, problems.join("\n")) unless problems.empty?

            read.flat_map(&:entries)
          end
        end
      end
    end
  end
end
