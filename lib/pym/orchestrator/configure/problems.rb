# frozen_string_literal: true

require_relative("checks/given_twice")
require_relative("checks/not_utf8_values")
require_relative("checks/nul_in_patterns")
require_relative("checks/outside_patterns")
require_relative("checks/unknown_language_construct_names")
require_relative("checks/unknown_option")
require_relative("checks/wrong_type")
require_relative("checks/zone_order")
require_relative("settings")

module PokaYokeMutation
  module Orchestrator
    class Configure
      class Problems
        SHAPE = [Checks::UnknownOption, Checks::WrongType].freeze
        private_constant(:SHAPE)

        def initialize(settings, root)
          @settings = settings
          @root = root
        end

        def to_a
          @settings.flat_map { |setting| about(setting) } + among_settings
        end

        private def among_settings
          repeated = Settings.repeated(@settings).flat_map { |group| Checks::GivenTwice.new(group).to_a }
          repeated + Checks::ZoneOrder.new(Settings.merge(@settings)).to_a
        end

        private def about(setting)
          of_the_option = SHAPE.lazy.map { |check| check.new(setting).to_a }
          of_the_option.find(&:any?) || of_the_value(setting)
        end

        private def of_the_value(setting)
          [
            Checks::NulInPatterns.new(setting),
            Checks::NotUtf8Values.new(setting),
            Checks::OutsidePatterns.new(setting, @root),
            Checks::UnknownLanguageConstructNames.new(setting),
          ].flat_map(&:to_a)
        end
      end
    end
  end
end
