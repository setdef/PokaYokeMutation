# frozen_string_literal: true

require "ferro/usage_lib"
require_relative("../../failures/raised")
require_relative("../mistake")
require_relative("complaint")
require_relative("refusal")
require_relative("typed_line")
require_relative("word")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Usage
        class Line
          include Failures::Raised

          PROGRAM = "pym"
          AFTER_SEPARATOR = Ferro::UsageLib::Error::UsageErr::ArgRequiresDoubleDash
          HELP = Ferro::UsageLib::Error::UsageErr::Help
          private_constant(:PROGRAM, :AFTER_SEPARATOR, :HELP)

          def initialize(spec, table)
            @spec = spec
            @table = table
          end

          def words(line)
            # The tokens of the program's name and the command come first.
            pairs = explained(line).tokens.drop(2).zip(line.words)
            pairs.map { |token, typed| Word.new(token, _ = typed) }
          rescue Ferro::UsageLib::Miette::Error
            raise(Mistake, Refusal.new(rescued, line, @table).to_s)
          end

          private def explained(line)
            output = Ferro::UsageLib::Parser.new(@spec).explain([PROGRAM, line.command, *line.texts])
            fault = fault_message(output.errors, line)
            raise(Mistake, fault) if fault

            output
          end

          private def fault_message(errors, line)
            # usage-lib refuses a word after a channel of pym serve and marks it Refused, and pym
            # serve reports that word in a message of its own.
            fault = errors.find { |error| !error.is_a?(AFTER_SEPARATOR) }
            fault.is_a?(HELP) ? needless_help(line) : fault&.message
          end

          private def needless_help(line)
            # pym shows the help for a -h or --help that has no value before usage-lib reads the line,
            # so the help that usage-lib answers is for one that has a value.
            given = _ = @table.help_with_value(line.words)
            Complaint.needless(given.name)
          end
        end
      end
    end
  end
end
