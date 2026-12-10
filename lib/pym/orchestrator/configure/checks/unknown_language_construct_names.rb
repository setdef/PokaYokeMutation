# frozen_string_literal: true

require_relative("../../language_constructs/error_simulator/names")
require_relative("../types")

module PokaYokeMutation
  module Orchestrator
    class Configure
      module Checks
        class UnknownLanguageConstructNames
          def initialize(setting)
            @setting = setting
            @names = LanguageConstructs::ErrorSimulator::NAMES
          end

          def to_a
            return [] unless @setting.name == "permit"

            unknown = Types.strings(@setting.value).filter { |name| Types.utf8?(name) } - @names
            unknown.empty? ? [] : [message(unknown)]
          end

          private def message(unknown)
            what = unknown.one? ? "an unknown language construct name" : "unknown language construct names"
            "#{@setting.mention} has #{what}: #{unknown.join(', ')}. The valid names are #{@names.join(', ')}."
          end
        end
      end
    end
  end
end
