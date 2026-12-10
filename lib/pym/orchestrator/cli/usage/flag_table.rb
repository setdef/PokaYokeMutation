# frozen_string_literal: true

require "did_you_mean"
require_relative("typed_word")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Usage
        class FlagTable
          def initialize(flags, plain, help)
            @flags = flags.to_h { |flag| [flag.long_name, flag] }
            @longs = flags.select(&:short_name).to_h(&:short_and_long)
            @plain = plain.to_h { |flag| [flag.name, flag] }
            @help = help
          end

          def flag(name)
            @flags[name]
          end

          def long_name(short)
            @longs[short].to_s
          end

          def plain(name)
            @plain[name]
          end

          def short_names
            @flags.values.filter_map(&:short_name)
          end

          def suggest(flag)
            DidYouMean::SpellChecker.new(dictionary: @flags.values.flat_map(&:spellings)).correct(flag).first
          end

          def asks_for_help?(word)
            TypedWord.of(word).asks_for?(@help)
          end

          def help_with_value(words)
            words.find { |word| word.given_a_value?(@help) }
          end
        end
      end
    end
  end
end
