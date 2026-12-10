# frozen_string_literal: true

require_relative("../types")

module PokaYokeMutation
  module Orchestrator
    class Configure
      module Checks
        class NotUtf8Values
          EXEMPT = %w[scope].freeze
          public_constant(:EXEMPT)

          def initialize(setting)
            @setting = setting
          end

          def to_a
            return [] if EXEMPT.include?(@setting.name)

            Types.strings(@setting.value).filter_map do |value|
              next if Types.utf8?(value)

              "#{@setting.mention} has the value #{value.inspect}, which isn't valid UTF-8."
            end
          end
        end
      end
    end
  end
end
