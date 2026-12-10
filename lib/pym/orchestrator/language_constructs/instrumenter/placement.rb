# frozen_string_literal: true

require_relative "descent"
require_relative "lineage"
require_relative "span"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      class Instrumenter
        class Placement
          def self.nodes_for(tree, red_rabbit, bodies)
            new(red_rabbit, bodies).holders_in(tree)
          end

          def initialize(red_rabbit, bodies)
            @red_rabbit = red_rabbit
            @openers = bodies.filter_map { |heredoc, body| Span.of(heredoc.location) if red_rabbit.inside?(body) }
          end

          def holders_in(tree)
            Descent.new(lineages: path_below(Lineage.root(tree))).holders
          end

          private def path_below(lineage)
            child = child_covering(lineage.node)
            child ? [lineage, *path_below(lineage.descend(child))] : [lineage]
          end

          private def child_covering(node)
            node.compact_child_nodes.find { |child| covers?(child) }
          end

          private def covers?(node)
            # An edit inside a heredoc's body lies outside the location of the
            # heredoc's opener and of every node around it, so a node holds such
            # an edit when its location holds the opener.
            location = node.location
            @red_rabbit.inside?(location) || @openers.any? { |opener| opener.within?(location) }
          end
        end
      end
    end
  end
end
