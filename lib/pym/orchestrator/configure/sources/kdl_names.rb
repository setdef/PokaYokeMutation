# frozen_string_literal: true

require "did_you_mean"
require_relative("../config")
require_relative("../types")

module PokaYokeMutation
  module Orchestrator
    class Configure
      module Sources
        class KdlNames
          KEBAB_CASE = /\A[a-z][a-z0-9]*(?:-[a-z0-9]+)*\z/
          private_constant(:KEBAB_CASE)

          def self.kebab_case?(written)
            written.split(".", -1).all?(KEBAB_CASE)
          end

          def initialize(origin)
            @origin = origin
            @options = Config::OPTIONS.keys.to_h { |option| [origin.spell(option), option] }
          end

          def option(keys)
            @options[keys.join(".")]
          end

          def group?(keys)
            prefix = "#{keys.join('.')}."
            @options.each_key.any? { |spelled| spelled.start_with?(prefix) }
          end

          def patterns?(keys)
            Types::PATTERN_LISTS.include?(option(keys).to_s)
          end

          def list?(keys)
            name = option(keys)
            name ? Types::KINDS[name].list? : false
          end

          def keys_of(keys)
            name = option(keys) or return keys

            parts = name.split(".")
            keys.map { |key| parts.shift(key.count(".") + 1).join(".") }
          end

          def mention(keys)
            %("#{keys.join('.')}" in #{@origin.label})
          end

          def nearest(keys)
            kebab = keys.map { |key| key.gsub(/(?<=[a-z0-9])(?=[A-Z])/, "-").tr("_", "-").downcase }
            guess = kebab.join(".")
            return guess if @options.key?(guess)

            DidYouMean::SpellChecker.new(dictionary: @options.keys).correct(guess).first
          end
        end
      end
    end
  end
end
