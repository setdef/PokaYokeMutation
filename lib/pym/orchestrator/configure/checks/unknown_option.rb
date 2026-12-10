# frozen_string_literal: true

require "did_you_mean"
require_relative("../config")

module PokaYokeMutation
  module Orchestrator
    class Configure
      module Checks
        class UnknownOption
          def initialize(setting)
            @setting = setting
            @name = setting.name
          end

          def to_a
            return [] if Config::OPTIONS.key?(@name)

            ["Unknown option #{@setting.mention}.#{suggestion}"]
          end

          private def suggestion
            nearest = DidYouMean::SpellChecker.new(dictionary: Config::OPTIONS.keys).correct(@name).first(1)
            nearest.sum("") { |option| %( Did you mean "#{@setting.spell(option)}"?) }
          end
        end
      end
    end
  end
end
