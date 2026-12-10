# frozen_string_literal: true

require "prism"
require_relative "../../shared_kernel/language_constructs/syntax"
require_relative "../../shared_kernel/verification/red_rabbit"
require_relative "instrumenter/error"
require_relative "instrumenter/heredoc_body"
require_relative "instrumenter/outcomes"
require_relative "instrumenter/parsing/pool"
require_relative "instrumenter/placement"
require_relative "instrumenter/result"
require_relative "instrumenter/splice"
require_relative "source_code/heredocs"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      class Instrumenter
        ANYWHERE = -> (_location) { true }
        private_constant(:ANYWHERE)

        def initialize(source, pool, room = ANYWHERE)
          result = pool.syntax.parse(source)
          raise(Error.unparsable(result.errors, "source")) unless result.success?

          @source = source
          @tree = result.value
          @pool = pool
          @room = room
        end

        def instrument(red_rabbits)
          outcomes = outcomes(red_rabbits)
          Result.new(source: spliced(outcomes.filter_map(&:site)), skipped: outcomes.filter_map(&:skip))
        end

        def outcomes(red_rabbits)
          heredocs = SourceCode::Heredocs.in(@tree)
          # @type var bodies: Array[[SourceCode::Heredocs::node, Span]]
          bodies = heredocs.map { |heredoc| [heredoc, HeredocBody.of(heredoc, heredocs)] }
          Outcomes.new(@source, heredocs, @pool).all(red_rabbits) { |red_rabbit| holders(red_rabbit, bodies) }
        end

        def spliced(sites)
          parsed(Splice.new(@source, sites).output)
        end

        private def holders(red_rabbit, bodies)
          Placement.nodes_for(@tree, red_rabbit, bodies).select { |node| @room.call(node.location) }
        end

        private def parsed(output)
          instrumented = output.force_encoding(@source.encoding)
          errors = @pool.syntax.parse(instrumented).errors
          return instrumented if errors.empty?

          raise(Error.unparsable(errors, "instrumented source"))
        end
      end
    end
  end
end
