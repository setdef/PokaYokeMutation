# frozen_string_literal: true

require_relative "../../../shared_kernel/language_constructs/patch"
require_relative "../../../shared_kernel/language_constructs/patches"
require_relative "span"

module PokaYokeMutation
  module Orchestrator
    module LanguageConstructs
      class Instrumenter
        class PlainRedRabbit < Data.define(:red_rabbit, :bodies, :node)
          def self.of(red_rabbit, bodies, location)
            new(red_rabbit:, bodies:, node: Span.of(location))
          end

          def patches
            patch = SharedKernel::LanguageConstructs::Patch
            [*edits, patch.insert(node.start_offset, "("), patch.insert(node.end_offset, ")")]
          end

          def text(source)
            SharedKernel::LanguageConstructs::Patches.apply(source, patches)
          end

          def parse(source, syntax)
            syntax.parse(text(source))
          end

          def valid?(source, syntax)
            parse(source, syntax).success?
          end

          def inside
            inner = edits.select { |patch| patch.within?(node) }
            Span.grown(node, inner.sum(&:growth)).shifted(1)
          end

          private def edits
            patch = SharedKernel::LanguageConstructs::Patch
            [*bodies.map { |body| patch.remove(body) }, patch.replace(red_rabbit, red_rabbit.replacement)]
          end

          # @dynamic red_rabbit, bodies, node
        end
      end
    end
  end
end
