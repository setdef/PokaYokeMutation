# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    class Plan
      class Fates
        NONE = Array(nil).freeze
        private_constant(:NONE)

        def initialize(map, before_hook)
          @map = map
          @before_hook = before_hook
        end

        def sort(red_rabbits, paths)
          Hash.new(NONE).merge(red_rabbits.group_by { |red_rabbit| of(red_rabbit, paths) })
        end

        private def of(red_rabbit, paths)
          # A file that loaded before the hook has no switch in it, so a
          # poka-yoke can't run its red rabbits, and Ignored with that reason
          # says more than NoControls would.
          return :before_hook if @before_hook.include?(red_rabbit, paths)

          id = red_rabbit.id
          return :static if @map.ignored?(id)

          @map.poka_yokes(id).any? ? :run : :no_controls
        end
      end
    end
  end
end
