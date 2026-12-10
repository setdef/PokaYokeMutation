# frozen_string_literal: true

require "ferro/kdl"

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Init
        class ConfigText
          def initialize(options, origin)
            @options = options
            @origin = origin
          end

          def to_s
            @options.sum("") { |name, value| line(name, value) }
          end

          private def line(name, value)
            # ferro-kdl writes each value as KDL does: bare where KDL reads a bare word as the
            # same text, and in quotes where it doesn't, as for a pattern or a keyword.
            words = (value.is_a?(Array) ? value : [value]).map { |item| Ferro::Kdl::KdlValue.from(item).to_s }
            "#{[@origin.spell(name.to_s), *words].join(' ')}\n"
          end
        end
      end
    end
  end
end
