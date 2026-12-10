# frozen_string_literal: true

require_relative("../../../shared_kernel/generic/project_paths/boundary")
require_relative("../types")

module PokaYokeMutation
  module Orchestrator
    class Configure
      module Checks
        class OutsidePatterns
          LEAVE_OUT = { scope: "!" }.freeze
          NUL = "\0"
          private_constant(:LEAVE_OUT, :NUL)

          def initialize(setting, root)
            @setting = setting
            @boundary = SharedKernel::Generic::ProjectPaths::Boundary.new(root)
          end

          def to_a
            return [] unless Types::PATTERN_LISTS.include?(@setting.name)

            resolvable.filter_map do |pattern|
              next unless outside?(pattern)

              "#{@setting.mention} has the pattern #{pattern.inspect}, which is outside the project's root."
            end
          end

          private def resolvable
            # NulInPatterns reports a pattern with a NUL byte, and
            # File.absolute_path raises on it.
            Types.strings(@setting.value).reject { |pattern| pattern.include?(NUL) }
          end

          private def outside?(pattern)
            @boundary.outside_pattern?(pattern.b.delete_prefix(LEAVE_OUT.fetch(@setting.name.to_sym, "")))
          end
        end
      end
    end
  end
end
