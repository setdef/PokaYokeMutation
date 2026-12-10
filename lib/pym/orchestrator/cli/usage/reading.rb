# frozen_string_literal: true

require_relative("../../configure/origin")
require_relative("../mistake")
require_relative("complaint")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Usage
        class Reading
          attr_reader :options

          def initialize(table)
            @table = table
            @options = {}
            @given = []
          end

          def given?(plain_flag)
            @given.include?(plain_flag)
          end

          def give(name)
            @table.plain(name)&.then { |plain| @given << plain }
          end

          def switch?(name)
            @table.flag(name)&.switch? == true
          end

          def switch(name, on)
            flag = @table.flag(name)
            @options[flag.option] = on if flag&.switch?
          end

          def set(name, text)
            # pym.usage.kdl and Flags hold the same flags, which UsageFlagsSpecTest checks, so every
            # flag that takes a value has its Flag.
            flag = _ = @table.flag(name)
            option = flag.option
            value = flag.read(text, @options[option])
            refuse(flag.none_complaint(name, value))
            @options[option] = value
          end

          private def refuse(complaint)
            raise(Mistake, complaint) if complaint
          end

          # @dynamic options
        end
      end
    end
  end
end
