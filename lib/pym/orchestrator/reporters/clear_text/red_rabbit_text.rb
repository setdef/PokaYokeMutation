# frozen_string_literal: true

require_relative "../../../shared_kernel/generic/escaping"

module PokaYokeMutation
  module Orchestrator
    module Reporters
      module ClearText
        class RedRabbitText
          def initialize(red_rabbit, poka_yokes_ran, ink)
            @red_rabbit = red_rabbit
            @poka_yokes_ran = poka_yokes_ran
            @ink = ink
          end

          def lines
            excerpt = @red_rabbit.excerpt
            [
              "[#{@red_rabbit.status}] #{@red_rabbit.construct_name}",
              where,
              *quoted("-", :red, excerpt.original),
              *quoted("+", :green, excerpt.changed),
              *@poka_yokes_ran.lines,
              "",
            ]
          end

          private def where
            start = @red_rabbit.location.start
            [
              @ink.paint(:cyan, @red_rabbit.display_path),
              @ink.paint(:yellow, start.line.to_s),
              @ink.paint(:yellow, start.column.to_s),
            ].join(":")
          end

          private def quoted(sign, color, text)
            text.split(/\r?\n/).filter_map { |line| row(sign, color, line) unless line.empty? }
          end

          private def row(sign, color, line)
            @ink.paint(color, "#{sign}   #{SharedKernel::Generic::Escaping.line(line)}")
          end
        end
      end
    end
  end
end
