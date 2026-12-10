# frozen_string_literal: true

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Usage
        class TypedWord < Data.define(:word, :text)
          EQUALS = "="
          private_constant(:EQUALS)

          def self.of(word)
            # usage-lib reads only valid UTF-8, and reads each byte that isn't as U+FFFD. So the
            # value comes from the word as typed, kept as bytes where it isn't valid in its
            # encoding, for the checks of Configure to refuse.
            new(word.valid_encoding? ? word : word.b, String.new(word, encoding: Encoding::UTF_8).scrub)
          end

          def valued?
            word.include?(EQUALS)
          end

          def value
            word.split(EQUALS, 2).last
          end

          def name
            word.split(EQUALS, 2).first.to_s
          end

          def asks_for?(flag)
            # The flag alone, or its short form at the start of a bundle such as
            # -hv, with no value after an =.
            return false if valued?

            flag.long.include?(word.delete_prefix("--")) || word.start_with?(*flag.short.map { |short| "-#{short}" })
          end

          def given_a_value?(flag)
            valued? && TypedWord.of(name).asks_for?(flag)
          end

          def spellings
            # @type var pairs: Array[[String, String]]
            pairs = [[text, word]]
            pairs << [text.split(EQUALS, 2).last, value] if valued?
            pairs
          end

          # @dynamic word, text
        end
      end
    end
  end
end
