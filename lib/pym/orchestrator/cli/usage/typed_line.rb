# frozen_string_literal: true

require_relative("typed_word")

module PokaYokeMutation
  module Orchestrator
    class CLI
      module Usage
        class TypedLine
          attr_reader :command, :words, :typed_command

          def initialize(command, words, typed_command = command)
            @command = command
            @typed_command = typed_command
            @words = words.map { |word| TypedWord.of(word) }
          end

          def texts
            @words.map(&:text)
          end

          def typed(text)
            @words.flat_map(&:spellings).to_h.fetch(text, text)
          end

          def attached(token, short_names)
            # usage-lib reads the rest of the word of a short flag that takes a
            # value, as in -c4 or -s=b, as more short flags, and refuses the first
            # that isn't one.
            joined = short_names.map { |short| "#{short}#{token.delete_prefix('-')}" }
            (texts & joined).first
          end

          # @dynamic command, words, typed_command
        end
      end
    end
  end
end
