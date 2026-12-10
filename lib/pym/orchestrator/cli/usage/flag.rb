# frozen_string_literal: true

require_relative("../../configure/origin")
require_relative("../../configure/reporter_names")
require_relative("complaint")
require_relative("flag_text")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Usage
        class Flag < Data.define(:option, :argument, :convert)
          SHORT = { scope: "-s", concurrency: "-c" }.freeze
          LISTS = %i[list list_or_none].freeze
          private_constant(:SHORT, :LISTS)

          def switch?
            convert == :switch
          end

          def list?
            LISTS.include?(convert)
          end

          def none_alone?
            convert == :list_or_none
          end

          def none_complaint(name, value)
            return unless list? && Array(value).include?(Configure::Origin::NONE)
            return Complaint.none_in_list(name) unless none_alone?

            Complaint.none_with_reporters(name) unless Configure::ReporterNames.none_alone?(value)
          end

          def long_name
            Configure::Origin.flags.spell(option)
          end

          def short_name
            SHORT[option.to_sym]
          end

          def short_and_long
            [short_name, long_name]
          end

          def spellings
            switch? ? [long_name, long_name.sub("--", "--no-")] : [long_name]
          end

          def read(word, earlier)
            return [*earlier, *FlagText.list(word)] if list?

            FlagText.public_send(convert, word)
          end

          # @dynamic option, argument, convert
        end
      end
    end
  end
end
