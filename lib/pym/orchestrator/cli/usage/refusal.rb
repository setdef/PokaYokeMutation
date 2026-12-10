# frozen_string_literal: true

require "ferro/usage_lib"
require_relative("complaint")
require_relative("joined_value")
require_relative("outside_choices")
require_relative("stray_word")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Usage
        class Refusal
          INVALID_FLAG = Ferro::UsageLib::Error::UsageErr::InvalidFlag
          NEEDS_VALUE = "requires an argument"
          FILE = "--config-file"
          private_constant(:INVALID_FLAG, :NEEDS_VALUE, :FILE)

          def initialize(error, line, table)
            @error = error
            @line = line
            @table = table
          end

          def to_s
            invalid = @error.downcast_ref(INVALID_FLAG)
            return flag(_ = invalid) if invalid

            message = @error.message
            (OutsideChoices.of(message, @line) || StrayWord.of(message, @line, @table.flag(FILE)) || message).to_s
          end

          private def flag(invalid)
            token = invalid.token
            return Complaint.missing(token) if invalid.reason == NEEDS_VALUE

            attached = @line.attached(token, @table.short_names)
            return JoinedValue.of(attached, @table).to_s if attached

            named(@line.typed(token).split("=", 2).first.to_s)
          end

          private def named(name)
            # usage-lib reads -h=1 as -h with more short flags after it.
            @table.asks_for_help?(name) ? Complaint.needless(name) : Complaint.unknown(@table, name)
          end
        end
      end
    end
  end
end
