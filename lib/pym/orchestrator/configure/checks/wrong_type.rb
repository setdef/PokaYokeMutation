# frozen_string_literal: true

require_relative("../../wording/sentence_list")
require_relative("../types")

module PokaYokeMutation
  module Orchestrator
    class Configure
      module Checks
        class WrongType
          def initialize(setting)
            @setting = setting
            @kind = Types::KINDS[setting.name]
          end

          def to_a
            value = @setting.value
            return [] if @kind.accepts?(value)

            limits = @kind.limits
            [limits.choices.empty? ? wrong_type(value) : outside(value, limits)]
          end

          private def wrong_type(value)
            origin = @setting.origin
            "#{@setting.mention} takes #{@kind.described_for(origin)}, but its value is #{origin.show(value)}."
          end

          private def outside(value, limits)
            listed = Wording::SentenceList.new(limits.choices.map(&:inspect), "or")
            nearest = limits.nearest(value)
            hint = nearest ? %( Did you mean "#{nearest}"?) : ""
            "#{@setting.mention} is #{@setting.origin.show(value)}, but pym takes only #{listed} for it.#{hint}"
          end
        end
      end
    end
  end
end
